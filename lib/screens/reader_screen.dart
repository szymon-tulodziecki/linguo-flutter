import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/captured_word.dart';
import '../data/library_book.dart';
import '../services/book_content.dart';
import '../services/library_service.dart';
import '../services/reader_pagination.dart';
import '../services/word_capture.dart';
import '../widgets/language_picker.dart';
import '../widgets/reader/reader_footer.dart';
import '../widgets/reader/reader_viewport.dart';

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
  final _viewport = GlobalKey<ReaderViewportState>();
  late final _capture = WordCapture(
    book: widget.book,
    saveWord: widget.saveWord,
    onMessage: _message,
  );
  ReaderPagination? _document;
  String? _error;
  int _page = 0, _pages = 0, _chapter = 0;
  bool _selecting = false, _fullscreen = false;
  Future<void> _progress = Future.value();

  @override
  void initState() {
    super.initState();
    _open();
  }

  @override
  void dispose() {
    _capture.dispose();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    super.dispose();
  }

  Future<void> _open() async {
    try {
      final chapters = await (widget.loadChapters ?? BookContent.read)(
        widget.book.filePath,
      );
      await _capture.load();
      if (mounted) setState(() => _document = ReaderPagination(chapters));
    } catch (_) {
      if (mounted) {
        setState(
          () => _error = 'Could not open this EPUB. Try importing it again.',
        );
      }
    }
  }

  void _message(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(text), duration: const Duration(seconds: 3)),
      );
  }

  void _toggleFullscreen() {
    setState(() => _fullscreen = !_fullscreen);
    SystemChrome.setEnabledSystemUIMode(
      _fullscreen ? SystemUiMode.immersive : SystemUiMode.edgeToEdge,
    );
  }

  void _position(int page, int total, ReadingPage position, bool save) {
    setState(() {
      _page = page;
      _pages = total;
      _chapter = position.chapter;
    });
    if (!save || widget.loadChapters != null) return;
    _progress = _progress
        .then(
          (_) => LibraryService.updateProgress(
            widget.book,
            position.chapter,
            chapterCount: _document!.texts.length,
            lastOffset: position.offset,
          ),
        )
        .catchError((Object _) => _message('Could not save reading position.'));
  }

  @override
  Widget build(BuildContext context) {
    final document = _document;
    if (_error != null || document == null || document.texts.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: Text(widget.book.title)),
        body: Center(
          child: _error != null
              ? Text(_error!)
              : document == null
              ? const CircularProgressIndicator()
              : const Text('No text found in this EPUB.'),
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
                  onPressed: () =>
                      showLanguagePicker(context, bookId: widget.book.id),
                  tooltip: 'Translation languages',
                  icon: const Icon(Icons.translate),
                ),
                IconButton(
                  onPressed: () => setState(() => _selecting = !_selecting),
                  tooltip: _selecting ? 'Stop catching words' : 'Catch words',
                  isSelected: _selecting,
                  icon: const Icon(Icons.text_fields),
                ),
                IconButton(
                  onPressed: _toggleFullscreen,
                  tooltip: 'Full screen',
                  icon: const Icon(Icons.fullscreen),
                ),
              ],
            ),
      body: SafeArea(
        child: Stack(
          children: [
            ReaderViewport(
              key: _viewport,
              book: widget.book,
              document: document,
              capture: _capture,
              fullscreen: _fullscreen,
              selecting: _selecting,
              onToggleFullscreen: _toggleFullscreen,
              onPosition: _position,
            ),
            if (_fullscreen)
              Positioned(
                top: 4,
                right: 12,
                child: IconButton.filledTonal(
                  onPressed: _toggleFullscreen,
                  tooltip: 'Leave full screen',
                  icon: const Icon(Icons.fullscreen_exit),
                ),
              ),
          ],
        ),
      ),
      bottomNavigationBar: _fullscreen
          ? null
          : ReaderFooter(
              page: _page,
              pages: _pages,
              chapter: _chapter,
              chapters: document.texts.length,
              selecting: _selecting,
              onTurn: (direction) => _viewport.currentState?.turn(direction),
            ),
    );
  }
}
