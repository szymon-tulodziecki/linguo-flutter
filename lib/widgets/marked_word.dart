import 'package:flutter/material.dart';

class WordMark extends StatelessWidget {
  const WordMark({
    super.key,
    required this.word,
    required this.style,
    required this.color,
  });

  final String word;
  final TextStyle style;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _MarkPainter(color),
      child: Text(word, style: style.copyWith(height: 1)),
    );
  }
}

InlineSpan wordMarkSpan(
  String word, {
  required TextStyle style,
  required Color color,
}) {
  return WidgetSpan(
    alignment: PlaceholderAlignment.baseline,
    baseline: TextBaseline.alphabetic,
    child: WordMark(word: word, style: style, color: color),
  );
}

class _MarkPainter extends CustomPainter {
  const _MarkPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    const over = 3.0;
    final top = h * 0.10;
    final bottom = h * 1.0;

    final rect = RRect.fromLTRBR(
      -over,
      top,
      w + over,
      bottom,
      const Radius.circular(4),
    );
    canvas.drawRRect(rect, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_MarkPainter oldDelegate) => oldDelegate.color != color;
}
