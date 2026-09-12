import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import '../../services/reader_pagination.dart';
import '../../services/word_capture.dart';
import '../../theme/app_theme.dart';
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
  @override
  void dispose() {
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
      for (final match in WordText.tokens.allMatches(page.text)) {
        spans.add(TextSpan(text: page.text.substring(end, match.start)));
        final id = '${page.chapter}:${page.offset + match.start}';
        final recognizer = widget.selecting
            ? (_recognizers.putIfAbsent(id, TapGestureRecognizer.new)
                ..onTap = () => widget.capture.capture(
                  match.group(0)!,
                  id,
                  widget.document.sentenceAt(
                    page,
                    match.start,
                    match.group(0)!.length,
                  ),
                ))
            : null;
        spans.add(
          TextSpan(
            text: match.group(0),
            recognizer: recognizer,
            style: widget.capture.marked.contains(id)
                ? widget.style.copyWith(backgroundColor: wordMarkColor(context))
                : widget.style,
          ),
        );
        end = match.end;
      }
      spans.add(TextSpan(text: page.text.substring(end)));
      return Text.rich(
        TextSpan(style: widget.style, children: spans),
        textScaler: TextScaler.noScaling,
      );
    },
  );
}
