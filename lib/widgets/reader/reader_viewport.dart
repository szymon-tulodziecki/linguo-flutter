import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../data/library_book.dart';
import '../../services/reader_pagination.dart';
import '../../services/word_capture.dart';
import '../../theme/app_theme.dart';
import 'reader_page_text.dart';

class ReaderViewport extends StatefulWidget {
  const ReaderViewport({
    super.key,
    required this.book,
    required this.document,
    required this.capture,
    required this.fullscreen,
    required this.selecting,
    required this.onToggleFullscreen,
    required this.onPosition,
  });
  final LibraryBook book;
  final ReaderPagination document;
  final WordCapture capture;
  final bool fullscreen, selecting;
  final VoidCallback onToggleFullscreen;
  final void Function(int index, int total, ReadingPage position, bool save)
  onPosition;
  @override
  State<ReaderViewport> createState() => ReaderViewportState();
}

class ReaderViewportState extends State<ReaderViewport> {
  PageController? _pager;
  List<ReadingPage> _pages = [];
  String _layoutKey = '';
  int _page = 0;
  @override
  void dispose() {
    _pager?.dispose();
    super.dispose();
  }

  void turn(int direction) {
    final next = _page + direction;
    if (next < 0 || next >= _pages.length) return;
    _pager?.animateToPage(
      next,
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOutCubic,
    );
  }

  void _paginate(Size size, TextStyle style) {
    final key = '${size.width}:${size.height}:${style.fontSize}';
    if (_layoutKey == key) return;
    final previous = _pages.isEmpty ? null : _pages[_page];
    _pages = widget.document.paginate(size, style);
    _page = ReaderPagination.indexAt(
      _pages,
      previous?.chapter ?? widget.book.lastChapter,
      previous?.offset ?? widget.book.lastOffset,
    );
    _layoutKey = key;
    final oldController = _pager;
    _pager = PageController(initialPage: _page);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      oldController?.dispose();
      if (mounted && _pages.isNotEmpty) {
        widget.onPosition(_page, _pages.length, _pages[_page], false);
      }
    });
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final width = math.min(constraints.maxWidth, 760.0);
      final top = widget.fullscreen ? 56.0 : 20.0;
      final style = bookTextStyle(context)
          .copyWith(fontSize: MediaQuery.textScalerOf(context).scale(18));
      _paginate(
        Size(
          math.max(1, width - 48),
          math.max(1, constraints.maxHeight - top - 24),
        ),
        style,
      );
      return PageView.builder(
        key: ValueKey(_layoutKey),
        controller: _pager,
        physics: const PageScrollPhysics(parent: ClampingScrollPhysics()),
        itemCount: _pages.length,
        onPageChanged: (page) {
          _page = page;
          widget.onPosition(page, _pages.length, _pages[page], true);
        },
        itemBuilder: (context, index) => GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapUp: widget.selecting
              ? null
              : (details) {
                  if (details.localPosition.dx < constraints.maxWidth * .22) {
                    turn(-1);
                  } else if (details.localPosition.dx >
                      constraints.maxWidth * .78) {
                    turn(1);
                  } else {
                    widget.onToggleFullscreen();
                  }
                },
          child: Align(
            alignment: Alignment.topCenter,
            child: Container(
              width: width,
              padding: EdgeInsets.fromLTRB(24, top, 24, 24),
              child: ReaderPageText(
                key: ValueKey('${_layoutKey}_$index'),
                page: _pages[index],
                document: widget.document,
                capture: widget.capture,
                selecting: widget.selecting,
                style: style,
              ),
            ),
          ),
        ),
      );
    },
  );
}
