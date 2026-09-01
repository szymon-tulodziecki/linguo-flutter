import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/captured_word.dart';
import '../data/library_book.dart';
import '../services/book_content.dart';
import '../services/library_service.dart';
import '../services/word_service.dart';
import '../theme/app_theme.dart';

final _edges = RegExp(r"^[^\wÀ-ɏ]+|[^\wÀ-ɏ]+$");

const _tapWindow = Duration(milliseconds: 700);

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
  final _scroll = ScrollController();

  Set<String> _saved = {};
  List<BookChapter>? _chapters;
  String? _error;
  late int _index = widget.book.lastChapter;

  bool _selecting = false;
  bool _fullscreen = false;
  String? _previewId;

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
    _scroll.dispose();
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
      final chapters =
          await (widget.loadChapters ?? BookContent.read)(widget.book.filePath);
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

  Future<void> _goTo(int index) async {
    final chapters = _chapters;
    if (chapters == null || index < 0 || index >= chapters.length) return;
    _disposeRecognizers();
    _resetTaps();
    setState(() {
      _index = index;
      _previewId = null;
    });
    if (_scroll.hasClients) _scroll.jumpTo(0);
    await LibraryService.updateProgress(widget.book, index);
  }

  void _toggleFullscreen() {
    setState(() => _fullscreen = !_fullscreen);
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

  void _onWordTap(String id, String token, String sentence) {
    final word = _strip(token);
    if (word.isEmpty || _saved.contains(word.toLowerCase())) return;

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
      _save(word, sentence);
    }
  }

  Future<void> _save(String word, String sentence) async {
    final now = DateTime.now();
    final captured = CapturedWord(
      word: word,
      sentence: sentence.trim(),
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

  List<InlineSpan> _spansFor(int p, String paragraph, TextStyle style) {
    final spans = <InlineSpan>[];
    final tokens = paragraph.split(' ');

    for (var i = 0; i < tokens.length; i++) {
      final token = tokens[i];
      final id = '$p:$i';
      final isSaved = _saved.contains(_strip(token).toLowerCase());
      final text = i == tokens.length - 1 ? token : '$token ';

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

      if (!_selecting || isSaved) {
        spans.add(TextSpan(text: text, style: spanStyle));
        continue;
      }

      final recognizer = _recognizers.putIfAbsent(
        id,
        TapGestureRecognizer.new,
      )..onTap = () => _onWordTap(id, token, paragraph);

      spans.add(
        TextSpan(text: text, style: spanStyle, recognizer: recognizer),
      );
    }
    return spans;
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final chapters = _chapters;

    if (_error != null) {
      return Scaffold(
        appBar: AppBar(),
        body: _Message(
          icon: Icons.error_outline,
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
          title: 'Pusto w środku',
          detail: 'Nie znaleźliśmy tekstu w tym pliku EPUB.',
        ),
      );
    }

    return Scaffold(
      appBar: _fullscreen
          ? null
          : AppBar(
              title: Text(
                widget.book.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
              actions: [
                IconButton(
                  onPressed: _toggleSelecting,
                  tooltip: _selecting
                      ? 'Wyłącz zaznaczanie'
                      : 'Włącz zaznaczanie słów',
                  isSelected: _selecting,
                  icon: const Icon(Icons.text_fields),
                  selectedIcon: const Icon(Icons.text_fields),
                  style: IconButton.styleFrom(
                    backgroundColor: _selecting
                        ? rubric.withValues(alpha: 0.16)
                        : null,
                    foregroundColor: _selecting ? rubric : null,
                  ),
                ),
                IconButton(
                  onPressed: _toggleFullscreen,
                  tooltip: 'Pełny ekran',
                  icon: const Icon(Icons.fullscreen),
                ),
              ],
            ),
      body: Stack(
        children: [
          _pages(context, chapters, scheme),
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
          : _ChapterBar(
              index: _index,
              total: chapters.length,
              selecting: _selecting,
            ),
    );
  }

  Widget _pages(
    BuildContext context,
    List<BookChapter> list,
    ColorScheme scheme,
  ) {
    final chapter = list[_index];
    final style = bookTextStyle(context);
    final topPad = _fullscreen ? MediaQuery.of(context).padding.top + 32 : 16.0;

    return GestureDetector(
      onTap: _selecting ? null : _toggleFullscreen,
      onHorizontalDragEnd: (d) {
        final v = d.primaryVelocity ?? 0;
        if (v < -80) _goTo(_index + 1);
        if (v > 80) _goTo(_index - 1);
      },
      child: ListView.builder(
        controller: _scroll,
        padding: EdgeInsets.fromLTRB(24, topPad, 24, 48),
        itemCount: chapter.paragraphs.length + 1,
        itemBuilder: (context, i) {
          if (i == 0) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 20),
              child: Text(
                chapter.title,
                style: TextStyle(
                  fontFamily: bookFont,
                  fontSize: 22,
                  fontWeight: FontWeight.w600,
                  color: scheme.onSurface,
                ),
              ),
            );
          }

          final p = i - 1;
          return Padding(
            padding: const EdgeInsets.only(bottom: 18),
            child: Text.rich(
              TextSpan(children: _spansFor(p, chapter.paragraphs[p], style)),
            ),
          );
        },
      ),
    );
  }
}

class _ChapterBar extends StatelessWidget {
  const _ChapterBar({
    required this.index,
    required this.total,
    required this.selecting,
  });

  final int index;
  final int total;
  final bool selecting;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final percent = (((index + 1) / total) * 100).round();

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 10, 24, 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  '${index + 1} / $total',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const Spacer(),
                Text(
                  selecting
                      ? 'Trzy dotknięcia zapisują słowo'
                      : '$percent% przeczytane',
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
              child: LinearProgressIndicator(
                value: (index + 1) / total,
                minHeight: 4,
              ),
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
    required this.title,
    required this.detail,
  });

  final IconData icon;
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
            Icon(icon, size: 48, color: scheme.onSurfaceVariant),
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
