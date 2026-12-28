import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';

import '../../services/paginator.dart';
import '../../services/reader_pagination.dart';
import '../../services/word_capture.dart';
import '../../services/word_tap_sequence.dart';
import '../../theme/app_theme.dart';
import '../../theme/eink_theme.dart';
import '../../utils/word_text.dart';

class ReaderPageText extends StatefulWidget {
  const ReaderPageText({
    super.key,
    required this.page,
    required this.document,
    required this.capture,
    required this.selecting,
    required this.showOriginals,
    required this.style,
  });
  final ReadingPage page;
  final ReaderPagination document;
  final WordCapture capture;
  final bool selecting, showOriginals;
  final TextStyle style;
  @override
  State<ReaderPageText> createState() => _ReaderPageTextState();
}

class _ReaderPageTextState extends State<ReaderPageText> {
  final _recognizers = <String, TapGestureRecognizer>{};
  final _taps = WordTapSequence();
  @override
  void didUpdateWidget(covariant ReaderPageText oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.selecting != widget.selecting ||
        oldWidget.page != widget.page) {
      _taps.reset();
    }
  }

  @override
  void dispose() {
    _taps.reset();
    for (final r in _recognizers.values) {
      r.dispose();
    }
    super.dispose();
  }

  TapGestureRecognizer? _recognizer(
    ReadingPage page,
    String id,
    RegExpMatch match,
  ) {
    if (!widget.selecting) return null;
    final word = match.group(0)!;
    return _recognizers.putIfAbsent(id, TapGestureRecognizer.new)
      ..onTapCancel = _taps.reset
      ..onTap = () {
        if (!_taps.tap(id)) return;
        widget.capture.toggle(
          word,
          id,
          widget.document.sentenceAt(page, match.start, word.length),
        );
      };
  }

  TextStyle _markedStyle(BuildContext context, TextStyle style) =>
      style.copyWith(
        backgroundColor: wordMarkColor(context),
        decoration: isEink(context) ? TextDecoration.underline : null,
        decorationThickness: isEink(context) ? 2 : null,
      );

  String _idAt(RegExpMatch match) =>
      '${widget.page.chapter}:${widget.page.offset + match.start}';

  String _shown(RegExpMatch match) {
    final original = match.group(0)!;
    if (widget.showOriginals) return original;
    return widget.capture.translationAt(_idAt(match), original) ?? original;
  }

  TextStyle _fittingStyle(String text, Size size) {
    final shown = text.replaceAllMapped(
      WordText.tokens,
      (match) => _shown(match as RegExpMatch),
    );
    return shown == text
        ? widget.style
        : Paginator.fittingStyle(shown, widget.style, size);
  }

  List<InlineSpan> _spans(BuildContext context, String text, TextStyle style) {
    final marked = _markedStyle(context, style);
    final spans = <InlineSpan>[];
    var end = 0;
    for (final match in WordText.tokens.allMatches(text)) {
      final id = _idAt(match);
      spans
        ..add(TextSpan(text: text.substring(end, match.start)))
        ..add(
          TextSpan(
            text: _shown(match),
            recognizer: _recognizer(widget.page, id, match),
            style: widget.capture.marked.contains(id) ? marked : style,
          ),
        );
      end = match.end;
    }
    return spans..add(TextSpan(text: text.substring(end)));
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) => ListenableBuilder(
      listenable: widget.capture,
      builder: (context, _) {
        final text = widget.page.text.trimRight();
        final style = _fittingStyle(text, constraints.biggest);
        return Text.rich(
          TextSpan(style: style, children: _spans(context, text, style)),
          style: style.copyWith(inherit: false),
          textDirection: TextDirection.ltr,
          textWidthBasis: TextWidthBasis.parent,
          textScaler: TextScaler.noScaling,
        );
      },
    ),
  );
}
