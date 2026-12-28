import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../data/captured_word.dart';
import '../data/library_book.dart';
import '../services/book_content.dart';
import '../services/library_service.dart';
import '../services/reader_pagination.dart';
import '../services/word_capture.dart';
import '../theme/app_theme.dart';
import '../theme/eink_theme.dart';
import '../widgets/reader/reader_controls.dart';
import '../widgets/language_picker.dart';
import '../widgets/reader/reader_footer.dart';
import '../widgets/reader/reader_viewport.dart';
import '../app/study_scope.dart';
import '../services/study.dart';

class ReaderScreen extends StatefulWidget {
  const ReaderScreen({
    super.key,
    required this.book,
    this.loadChapters,
    this.saveWord,
    this.removeWord,
    this.loadWords,
  });
  final LibraryBook book;
  final Future<List<BookChapter>> Function(String path)? loadChapters;
  final Future<void> Function(CapturedWord word)? saveWord;
  final Future<void> Function(CapturedWord word)? removeWord;
  final Future<List<CapturedWord>> Function()? loadWords;
  @override
  State<ReaderScreen> createState() => _ReaderScreenState();
}

class _ReaderScreenState extends State<ReaderScreen> {
  late final Study _study = StudyScope.of(context);
  final _viewport = GlobalKey<ReaderViewportState>();
  late final _capture = WordCapture(
    study: _study,
    book: widget.book,
    saveWord: widget.saveWord,
    removeWord: widget.removeWord,
    loadWords: widget.loadWords,
    onMessage: _message,
  );
  ReaderPagination? _document;
  String? _error;
  int _page = 0, _pages = 0, _chapter = 0;
  bool _selecting = false, _showOriginals = false, _fullscreen = false;
  Future<void> _progress = Future.value();

  @override
  void initState() {
    super.initState();
    _open();
  }

  @override
  void dispose() {
    _capture.dispose();
    _study.translateWaiting();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    super.dispose();
  }

  Future<void> _open() async {
    try {
      final chapters = await (widget.loadChapters ?? BookContent.read)(
        widget.book.filePath,
      );
      final document = ReaderPagination(chapters);
      await _capture.load(chapters: document.texts);
      if (mounted) setState(() => _document = document);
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

  Future<void> _toggleSelection() async {
    if (!_selecting &&
        _study.preferences.sourceFor(widget.book.id, widget.book.language) ==
            _study.preferences.targetLanguage) {
      await showLanguagePicker(
        context,
        bookId: widget.book.id,
        bookLanguage: widget.book.language,
      );
      return;
    }
    setState(() => _selecting = !_selecting);
  }

  void _toggleOriginals() => setState(() => _showOriginals = !_showOriginals);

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
            _study.account,
            widget.book,
            position.chapter,
            chapterCount: _document!.texts.length,
            lastOffset: position.offset,
            readProgress: total <= 1 ? 0 : page / (total - 1),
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
              toolbarHeight: 48,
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
                ReaderControls(
                  capture: _capture,
                  bookId: widget.book.id,
                  bookLanguage: widget.book.language,
                  selecting: _selecting,
                  showOriginals: _showOriginals,
                  fullscreen: false,
                  onSelection: _toggleSelection,
                  onOriginals: _toggleOriginals,
                  onFullscreen: _toggleFullscreen,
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
              showOriginals: _showOriginals,
              onPosition: _position,
            ),
            if (_fullscreen)
              Positioned(
                top: 4,
                right: 12,
                child: Material(
                  color: Theme.of(context).scaffoldBackgroundColor,
                  borderRadius: BorderRadius.circular(cardRadius),
                  child: ReaderControls(
                    capture: _capture,
                    bookId: widget.book.id,
                    bookLanguage: widget.book.language,
                    selecting: _selecting,
                    showOriginals: _showOriginals,
                    fullscreen: true,
                    onSelection: _toggleSelection,
                    onOriginals: _toggleOriginals,
                    onFullscreen: _toggleFullscreen,
                  ),
                ),
              ),
          ],
        ),
      ),
      bottomNavigationBar: _fullscreen && !isEink(context)
          ? null
          : ReaderFooter(
              page: _page,
              pages: _pages,
              chapter: _chapter,
              chapters: document.texts.length,
              onTurn: (direction) => _viewport.currentState?.turn(direction),
            ),
    );
  }
}
