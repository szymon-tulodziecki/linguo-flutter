import 'package:flutter/material.dart';

import '../theme/linguo_theme.dart';

class WordMark extends StatelessWidget {
  const WordMark({
    super.key,
    required this.word,
    required this.style,
    this.color = LinguoColors.rubric,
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
  Color color = LinguoColors.rubric,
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

    const over = 3.5;
    final top = h * 0.08;
    final bottom = h * 1.02;

    final path = Path()
      ..moveTo(-over, top + 1.6)
      ..quadraticBezierTo(w * 0.48, top - 1.4, w + over, top + 0.7)
      ..lineTo(w + over, bottom - 1.1)
      ..quadraticBezierTo(w * 0.52, bottom + 1.5, -over, bottom - 0.5)
      ..close();

    canvas.drawPath(path, Paint()..color = color.withValues(alpha: 0.34));

    final sediment = Path()
      ..moveTo(-over, bottom - h * 0.16)
      ..quadraticBezierTo(
        w * 0.52,
        bottom + 1.5 - h * 0.13,
        w + over,
        bottom - h * 0.17,
      )
      ..lineTo(w + over, bottom - 1.1)
      ..quadraticBezierTo(w * 0.52, bottom + 1.5, -over, bottom - 0.5)
      ..close();

    canvas.drawPath(sediment, Paint()..color = color.withValues(alpha: 0.16));
  }

  @override
  bool shouldRepaint(_MarkPainter oldDelegate) => oldDelegate.color != color;
}
