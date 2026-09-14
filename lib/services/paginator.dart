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
    // A slice is laid out independently by the reader. Its leading/line breaks
    // can differ from the full chapter's metrics, so verify the actual slice.
    return [
      for (final candidate in pages.isEmpty ? [text] : pages)
        ..._fitSlices(candidate, style, size),
    ];
  }

  static Iterable<String> _fitSlices(
    String text,
    TextStyle style,
    Size size,
  ) sync* {
    final painter = TextPainter(textDirection: TextDirection.ltr);
    bool fits(String value) {
      painter.text = TextSpan(text: value.trimRight(), style: style);
      painter.layout(maxWidth: size.width);
      return painter.height <= size.height;
    }

    var rest = text;
    try {
      while (rest.isNotEmpty) {
        if (fits(rest)) {
          yield rest;
          break;
        }
        // Search grapheme boundaries, never split a surrogate/combining mark.
        final ends = <int>[0];
        for (final grapheme in rest.characters) {
          ends.add(ends.last + grapheme.length);
        }
        var low = 0, high = ends.length - 1;
        while (low < high) {
          final mid = (low + high + 1) ~/ 2;
          if (fits(rest.substring(0, ends[mid]))) {
            low = mid;
          } else {
            high = mid - 1;
          }
        }
        var end = ends[low == 0 ? 1 : low];
        final boundary = RegExp(r'\s+')
            .allMatches(rest.substring(0, end))
            .lastOrNull;
        if (boundary != null &&
            rest.substring(0, boundary.end).trim().isNotEmpty) {
          end = boundary.end;
        }
        yield rest.substring(0, end);
        rest = rest.substring(end);
      }
    } finally {
      painter.dispose();
    }
  }
}
