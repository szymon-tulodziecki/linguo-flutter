import 'package:flutter/widgets.dart';

class Paginator {
  static const _smallestShare = .7;
  static const _step = .02;

  static TextStyle fittingStyle(String text, TextStyle style, Size size) {
    final painter = TextPainter(textDirection: TextDirection.ltr);
    try {
      for (var share = 1.0; share > _smallestShare; share -= _step) {
        final smaller = style.copyWith(fontSize: style.fontSize! * share);
        painter
          ..text = TextSpan(text: text, style: smaller)
          ..layout(maxWidth: size.width);
        if (painter.height <= size.height) return smaller;
      }
      return style.copyWith(fontSize: style.fontSize! * _smallestShare);
    } finally {
      painter.dispose();
    }
  }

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

    final pages = _byLines(painter, lines, text, size.height);
    painter.dispose();
    return [
      for (final candidate in pages.isEmpty ? [text] : pages)
        ..._fitSlices(candidate, style, size),
    ];
  }

  static int _pageEnd(
    List<LineMetrics> lines,
    int first,
    double top,
    double height,
  ) {
    var end = first;
    while (end < lines.length &&
        lines[end].baseline + lines[end].descent - top <= height) {
      end++;
    }
    return end == first ? first + 1 : end;
  }

  static List<String> _byLines(
    TextPainter painter,
    List<LineMetrics> lines,
    String text,
    double height,
  ) {
    final pages = <String>[];
    var start = 0;
    var top = 0.0;
    var i = 0;
    while (i < lines.length) {
      final j = _pageEnd(lines, i, top, height);
      if (j >= lines.length) {
        if (start < text.length) pages.add(text.substring(start));
        return pages;
      }
      final next = lines[j].baseline - lines[j].ascent;
      final end = painter.getPositionForOffset(Offset(0, next + 1)).offset;
      if (end <= start) break;
      pages.add(text.substring(start, end));
      start = end;
      top = next;
      i = j;
    }
    if (start < text.length) pages.add(text.substring(start));
    return pages;
  }

  static Iterable<String> _fitSlices(
    String text,
    TextStyle style,
    Size size,
  ) sync* {
    final painter = TextPainter(textDirection: TextDirection.ltr);
    bool fits(String value) {
      painter
        ..text = TextSpan(text: value.trimRight(), style: style)
        ..layout(maxWidth: size.width);
      return painter.height <= size.height;
    }

    var rest = text;
    try {
      while (rest.isNotEmpty) {
        if (fits(rest)) {
          yield rest;
          break;
        }
        final end = _sliceEnd(rest, fits);
        yield rest.substring(0, end);
        rest = rest.substring(end);
      }
    } finally {
      painter.dispose();
    }
  }

  static int _sliceEnd(String rest, bool Function(String) fits) {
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
    final end = ends[low == 0 ? 1 : low];
    final boundary = RegExp(r'\s+')
        .allMatches(rest.substring(0, end))
        .lastOrNull;
    if (boundary != null && rest.substring(0, boundary.end).trim().isNotEmpty) {
      return boundary.end;
    }
    return end;
  }
}
