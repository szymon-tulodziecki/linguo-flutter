import 'package:flutter/widgets.dart';

class Paginator {
  static List<String> paginate({
    required String text,
    required TextStyle style,
    required Size size,
  }) {
    if (text.trim().isEmpty) return [];
    if (size.width <= 0 || size.height <= 0) return [text];

    final painter = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: TextDirection.ltr,
    )..layout(maxWidth: size.width);

    final lines = painter.computeLineMetrics();
    if (lines.isEmpty) {
      painter.dispose();
      return [text];
    }

    final pages = <String>[];
    var start = 0;
    var top = 0.0;
    var i = 0;

    while (i < lines.length) {
      var j = i;
      while (j < lines.length &&
          lines[j].baseline + lines[j].descent - top <= size.height) {
        j++;
      }
      if (j == i) j = i + 1;

      final atEnd = j >= lines.length;
      final end = atEnd
          ? text.length
          : painter
                .getPositionForOffset(
                  Offset(0, lines[j].baseline - lines[j].ascent + 1),
                )
                .offset;

      if (end <= start) break;

      pages.add(text.substring(start, end));
      start = end;
      if (!atEnd) top = lines[j].baseline - lines[j].ascent;
      i = j;
      if (atEnd) break;
    }

    if (start < text.length) pages.add(text.substring(start));

    painter.dispose();
    return pages.isEmpty ? [text] : pages;
  }
}
