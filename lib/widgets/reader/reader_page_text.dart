import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';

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
    required this.style,
  });
  final ReadingPage page;
  final ReaderPagination document;
  final WordCapture capture;
  final bool selecting;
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

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: widget.capture,
    builder: (context, _) {
      final page = widget.page;
      final spans = <InlineSpan>[];
      var end = 0;
      final text = page.text.trimRight();
      for (final match in WordText.tokens.allMatches(text)) {
        spans.add(TextSpan(text: page.text.substring(end, match.start)));
        final id = '${page.chapter}:${page.offset + match.start}';
        final recognizer = widget.selecting
            ? (_recognizers.putIfAbsent(id, TapGestureRecognizer.new)
                ..onTapCancel = _taps.reset
                ..onTap = () {
                  if (!_taps.tap(id)) return;
                  widget.capture.toggle(
                    match.group(0)!,
                    id,
                    widget.document.sentenceAt(
                      page,
                      match.start,
                      match.group(0)!.length,
                    ),
                  );
                })
            : null;
        spans.add(
          TextSpan(
            text: match.group(0),
            recognizer: recognizer,
            style: widget.capture.marked.contains(id)
                ? widget.style.copyWith(
                    backgroundColor: wordMarkColor(context),
                    decoration: isEink(context)
                        ? TextDecoration.underline
                        : null,
                  )
                : widget.style,
          ),
        );
        end = match.end;
      }
      spans.add(TextSpan(text: text.substring(end)));
      return Text.rich(
        TextSpan(style: widget.style, children: spans),
        // Do not inherit UI letter spacing/weight absent from pagination.
        style: widget.style.copyWith(inherit: false),
        textDirection: TextDirection.ltr,
        textWidthBasis: TextWidthBasis.parent,
        textScaler: TextScaler.noScaling,
      );
    },
  );
}
