import 'package:flutter/material.dart';

import '../../theme/app_theme.dart';
import '../../theme/eink_theme.dart';

class TypingFeedback extends StatelessWidget {
  const TypingFeedback({
    super.key,
    required this.correct,
    required this.answer,
    required this.attempt,
    required this.copying,
  });
  final bool correct, copying;
  final String answer, attempt;

  @override
  Widget build(BuildContext context) {
    final paper = isEink(context);
    final scheme = Theme.of(context).colorScheme;
    final accent = paper ? Colors.black : (correct ? teal : scheme.error);
    final body = paper ? Colors.black : ink;
    final muted = paper ? Colors.black : slate;

    return Semantics(
      liveRegion: true,
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: paper ? 14 : 16,
          vertical: paper ? 12 : 14,
        ),
        decoration: BoxDecoration(
          color: paper
              ? Colors.white
              : correct
              ? glassFill
              : Color.alphaBlend(
                  scheme.error.withValues(alpha: .045),
                  Colors.white,
                ),
          border: Border.all(
            color: paper
                ? Colors.black
                : correct
                ? rule
                : scheme.error.withValues(alpha: .25),
            width: paper ? 1.5 : 1,
          ),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  correct ? Icons.check_circle_outline : Icons.error_outline,
                  size: 18,
                  color: accent,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    correct ? 'Correct. One word closer.' : 'Correct answer',
                    style: TextStyle(
                      color: accent,
                      fontSize: 12,
                      letterSpacing: 1.2,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            if (!correct) ...[
              SizedBox(height: paper ? 10 : 12),
              Text(
                answer,
                style: TextStyle(
                  fontFamily: bookFont,
                  color: body,
                  fontSize: paper ? 26 : 32,
                  height: 1.2,
                ),
              ),
              if (attempt.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(
                  attempt,
                  style: TextStyle(
                    color: muted,
                    fontSize: 15,
                    decoration: TextDecoration.lineThrough,
                    decorationColor: muted,
                  ),
                ),
              ],
              if (!copying) ...[
                const SizedBox(height: 8),
                Text(
                  'You’ll practise this word again.',
                  style: TextStyle(color: muted, fontSize: 13),
                ),
              ],
            ],
          ],
        ),
      ),
    );
  }
}
