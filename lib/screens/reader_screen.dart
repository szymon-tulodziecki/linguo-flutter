import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/captured_word.dart';
import '../data/library_book.dart';
import '../services/book_content.dart';
import '../services/library_service.dart';
import '../services/paginator.dart';
import '../services/word_service.dart';
import '../theme/app_theme.dart';
import '../widgets/empty_art.dart';

final _edges = RegExp(r"^[^\wÀ-ɏ]+|[^\wÀ-ɏ]+$");
final _tokens = RegExp(r'\S+');

const _tapWindow = Duration(milliseconds: 700);
const _sentenceEnd = '.!?\n';

class ReaderScreen extends StatefulWidget {
  const ReaderScreen({
    super.key,
    required this.book,
    this.loadChapters,
    this.saveWord,
  });

  final LibraryBook book;

  final Future<List<BookChapter>> Function(String path)? loadChapters;

  final Future<void> Function(CapturedWord word)? saveWord;

  @override
  State<ReaderScreen> createState() => _ReaderScreenState();
}

class _ReaderScreenState extends State<ReaderScreen> {
  final _recognizers = <String, TapGestureRecognizer>{};
  final _pager = PageController();

  Set<String> _saved = {};
  List<BookChapter>? _chapters;
  String? _error;
  late int _index = widget.book.lastChapter;

  bool _selecting = false;
  bool _fullscreen = false;
  String? _previewId;
  int _page = 0;
  bool _turning = false;

  String _chapterText = '';
  List<String> _pages = const [];
  List<int> _starts = const [];
  String _pagesKey = '';

  String? _tapId;
  int _taps = 0;
  Timer? _tapTimer;

  @override
  void initState() {
    super.initState();
    _loadWords();
    _open();
  }

  @override
  void dispose() {
    _tapTimer?.cancel();
    _disposeRecognizers();
    _pager.dispose();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    super.dispose();
  }

  void _disposeRecognizers() {
    for (final r in _recognizers.values) {
      r.dispose();
    }
    _recognizers.clear();
  }

  Future<void> _loadWords() async {
    if (widget.saveWord != null) return;
    final words = await WordService.load();
    if (mounted) setState(() => _saved = words.map((w) => w.key).toSet());
  }

  Future<void> _open() async {
    try {
      final chapters = await (widget.loadChapters ?? BookContent.read)(
        widget.book.filePath,
      );
      if (!mounted) return;
      setState(() {
        _chapters = chapters;
        _index = _index.clamp(0, chapters.isEmpty ? 0 : chapters.length - 1);
      });
      if (chapters.isNotEmpty && chapters.length != widget.book.chapterCount) {
        await LibraryService.updateProgress(
          widget.book,
          _index,
          chapterCount: chapters.length,
        );
      }
    } catch (e) {
      if (mounted) setState(() => _error = '$e');
    }
  }

  Future<void> _goToChapter(int index) async {
    final chapters = _chapters;
    if (chapters == null || index < 0 || index >= chapters.length) {
      _turning = false;
      return;
    }
    _disposeRecognizers();
    _resetTaps();
    setState(() {
      _index = index;
      _page = 0;
      _previewId = null;
      _pagesKey = '';
    });
    if (_pager.hasClients) _pager.jumpToPage(0);
    _turning = false;
    await LibraryService.updateProgress(widget.book, index);
  }

  void _toggleFullscreen() {
    setState(() {
      _fullscreen = !_fullscreen;
      _pagesKey = '';
    });
    SystemChrome.setEnabledSystemUIMode(
      _fullscreen ? SystemUiMode.immersive : SystemUiMode.edgeToEdge,
    );
  }

  void _toggleSelecting() {
    _disposeRecognizers();
    _resetTaps();
    setState(() {
      _selecting = !_selecting;
      _previewId = null;
    });
  }

  void _resetTaps() {
    _tapTimer?.cancel();
    _tapId = null;
    _taps = 0;
  }

  String _strip(String token) => token.replaceAll(_edges, '');

  String _sentenceAt(int start, int end) {
    var from = 0;
    for (var i = start - 1; i >= 0; i--) {
      if (_sentenceEnd.contains(_chapterText[i])) {
        from = i + 1;
        break;
      }
    }
    var to = _chapterText.length;
    for (var i = end; i < _chapterText.length; i++) {
      if (_sentenceEnd.contains(_chapterText[i])) {
        to = i + 1;
        break;
      }
    }
    return _chapterText.substring(from, to).trim();
  }

  void _onWordTap(String id, String token, int globalStart) {
    final word = _strip(token);
    if (word.isEmpty) return;

    if (id != _tapId) {
      _tapId = id;
      _taps = 1;
    } else {
      _taps++;
    }

    _tapTimer?.cancel();
    _tapTimer = Timer(_tapWindow, _resetTaps);

    if (_taps == 2) setState(() => _previewId = id);

    if (_taps >= 3) {
      _resetTaps();
      setState(() => _previewId = null);
      if (_saved.contains(word.toLowerCase())) {
        _forget(word);
      } else {
        _save(word, _sentenceAt(globalStart, globalStart + token.length));
      }
    }
  }

  Future<void> _save(String word, String sentence) async {
    final now = DateTime.now();
    final captured = CapturedWord(
      word: word,
      sentence: sentence,
      addedAt: now,
      due: now,
      bookId: widget.book.id,
      bookTitle: widget.book.title,
    );

    if (widget.saveWord != null) {
      await widget.saveWord!(captured);
      if (mounted) setState(() => _saved = {..._saved, captured.key});
      return;
    }

    await WordService.add(captured);
    await _loadWords();
  }

  Future<void> _forget(String word) async {
    final key = word.toLowerCase();

    if (widget.saveWord != null) {
      setState(() => _saved = {..._saved}..remove(key));
      return;
    }

    final words = await WordService.load();
    for (final w in words) {
      if (w.key == key) {
        await WordService.remove(w);
        break;
      }
    }
    await _loadWords();
  }

  void _repaginate(BookChapter chapter, Size size, TextStyle style) {
    final key = '$_index:${size.width}x${size.height}';
    if (key == _pagesKey) return;

    _chapterText = '${chapter.title}\n\n${chapter.paragraphs.join('\n\n')}';
    _pages = Paginator.paginate(text: _chapterText, style: style, size: size);

    final starts = <int>[];
    var offset = 0;
    for (final page in _pages) {
      starts.add(offset);
      offset += page.length;
    }
    _starts = starts;
    _pagesKey = key;
    _disposeRecognizers();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(() {});
    });
  }

  List<InlineSpan> _spansFor(int page, TextStyle style) {
    final text = _pages[page];
    final base = _starts[page];
    final spans = <InlineSpan>[];
    var last = 0;

    for (final match in _tokens.allMatches(text)) {
      if (match.start > last) {
        spans.add(TextSpan(text: text.substring(last, match.start)));
      }

      final token = match.group(0)!;
      final id = '$page:${match.start}';
      final isSaved = _saved.contains(_strip(token).toLowerCase());

      var spanStyle = style;
      if (isSaved) {
        spanStyle = style.copyWith(backgroundColor: wordMarkColor(context));
      } else if (_previewId == id) {
        spanStyle = style.copyWith(
          background: Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.4
            ..color = rubric,
        );
      }

      if (_selecting) {
        final recognizer = _recognizers.putIfAbsent(
          id,
          TapGestureRecognizer.new,
        )..onTap = () => _onWordTap(id, token, base + match.start);
        spans.add(
          TextSpan(text: token, style: spanStyle, recognizer: recognizer),
        );
      } else {
        spans.add(TextSpan(text: token, style: spanStyle));
      }

      last = match.end;
    }

    if (last < text.length) spans.add(TextSpan(text: text.substring(last)));
    return spans;
  }

  @override
  Widget build(BuildContext context) {
    final chapters = _chapters;

    if (_error != null) {
      return Scaffold(
        appBar: AppBar(),
        body: _Message(
          icon: Icons.error_outline,
          asset: 'assets/icons/error.png',
          title: 'Nie udało się otworzyć książki',
          detail: _error!,
        ),
      );
    }

    if (chapters == null) {
      return Scaffold(
        appBar: AppBar(),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    if (chapters.isEmpty) {
      return Scaffold(
        appBar: AppBar(),
        body: const _Message(
          icon: Icons.menu_book_outlined,
          asset: 'assets/icons/empty-chapter.png',
          title: 'Pusto w środku',
          detail: 'Nie znaleźliśmy tekstu w tym pliku EPUB.',
        ),
      );
    }

    return Scaffold(
      appBar: _fullscreen ? null : _bar(),
      body: Stack(
        children: [
          _reader(context, chapters[_index]),
          if (_fullscreen)
            Positioned(
              right: 12,
              top: MediaQuery.of(context).padding.top + 12,
              child: IconButton.filledTonal(
                onPressed: _toggleFullscreen,
                tooltip: 'Wyjdź z pełnego ekranu',
                icon: const Icon(Icons.fullscreen_exit),
              ),
            ),
        ],
      ),
      bottomNavigationBar: _fullscreen
          ? null
          : _ReaderBar(
              page: _page,
              pages: _pages.length,
              chapter: _index,
              chapters: chapters.length,
              selecting: _selecting,
            ),
    );
  }

  AppBar _bar() => AppBar(
    title: Text(
      widget.book.title,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
    ),
    actions: [
      IconButton(
        onPressed: _toggleSelecting,
        tooltip: _selecting ? 'Wyłącz zaznaczanie' : 'Włącz zaznaczanie słów',
        icon: const Icon(Icons.text_fields),
        style: IconButton.styleFrom(
          backgroundColor: _selecting ? rubric.withValues(alpha: 0.16) : null,
          foregroundColor: _selecting ? rubric : null,
        ),
      ),
      IconButton(
        onPressed: _toggleFullscreen,
        tooltip: 'Pełny ekran',
        icon: const Icon(Icons.fullscreen),
      ),
    ],
  );

  Widget _reader(BuildContext context, BookChapter chapter) {
    final style = bookTextStyle(context);
    final top = _fullscreen ? MediaQuery.of(context).padding.top + 28 : 20.0;

    return LayoutBuilder(
      builder: (context, constraints) {
        final size = Size(
          constraints.maxWidth - 48,
          constraints.maxHeight - top - 24,
        );
        _repaginate(chapter, size, style);

        if (_pages.isEmpty) {
          return const Center(child: Text('Ten rozdział jest pusty.'));
        }

        return NotificationListener<OverscrollNotification>(
          onNotification: (n) {
            if (_turning || n.overscroll.abs() < 6) return false;
            _turning = true;
            _goToChapter(_index + (n.overscroll > 0 ? 1 : -1));
            return true;
          },
          child: GestureDetector(
            onTap: _selecting ? null : _toggleFullscreen,
            child: PageView.builder(
              controller: _pager,
              itemCount: _pages.length,
              onPageChanged: (p) => setState(() {
                _page = p;
                _previewId = null;
              }),
              itemBuilder: (context, page) => Padding(
                padding: EdgeInsets.fromLTRB(24, top, 24, 24),
                child: Text.rich(TextSpan(children: _spansFor(page, style))),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _ReaderBar extends StatelessWidget {
  const _ReaderBar({
    required this.page,
    required this.pages,
    required this.chapter,
    required this.chapters,
    required this.selecting,
  });

  final int page;
  final int pages;
  final int chapter;
  final int chapters;
  final bool selecting;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final progress = chapters == 0 ? 0.0 : (chapter + 1) / chapters;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 10, 24, 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Text(
                  pages == 0 ? '—' : '${page + 1} / $pages',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const Spacer(),
                Text(
                  selecting
                      ? 'Trzy dotknięcia zapisują i zdejmują słowo'
                      : 'Rozdział ${chapter + 1} z $chapters',
                  style: TextStyle(
                    fontSize: 12,
                    color: selecting ? rubric : scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(3),
              child: LinearProgressIndicator(value: progress, minHeight: 4),
            ),
          ],
        ),
      ),
    );
  }
}

class _Message extends StatelessWidget {
  const _Message({
    required this.icon,
    required this.asset,
    required this.title,
    required this.detail,
  });

  final IconData icon;
  final String asset;
  final String title;
  final String detail;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            EmptyArt(asset: asset, fallback: icon, size: 76),
            const SizedBox(height: 16),
            Text(
              title,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            Text(
              detail,
              textAlign: TextAlign.center,
              style: TextStyle(color: scheme.onSurfaceVariant),
            ),
          ],
        ),
      ),
    );
  }
}
