import 'package:flutter/material.dart';

import '../../theme/app_theme.dart';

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
    final colors = Theme.of(context).colorScheme;
    final color = correct ? coral : colors.error;
    return Semantics(
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: correct ? coral.withValues(alpha: .08) : colors.errorContainer,
          border: Border.all(color: color.withValues(alpha: .4)),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  correct ? Icons.check_circle_outline : Icons.error_outline,
                  color: color,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    correct ? 'Correct. One word closer.' : 'Not quite',
                    style: TextStyle(color: color, fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ),
            if (!correct) ...[
              const SizedBox(height: 12),
              if (attempt.isNotEmpty)
                Text(
                  attempt,
                  style: TextStyle(
                    color: color,
                    decoration: TextDecoration.lineThrough,
                    decorationColor: color,
                    fontSize: 20,
                  ),
                ),
              const SizedBox(height: 6),
              Text(
                'It was: $answer',
                style: TextStyle(
                  color: color,
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                copying
                    ? 'Type the correct word below to continue. It will still return later without the hint.'
                    : 'Read the correction, then confirm. This word will return later in this session.',
                style: TextStyle(color: colors.onErrorContainer, height: 1.4),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
