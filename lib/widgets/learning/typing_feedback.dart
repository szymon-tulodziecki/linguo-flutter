import 'package:material_ui/material_ui.dart';

import '../../theme/app_theme.dart';
import '../../theme/eink_theme.dart';
import '../../utils/word_text.dart';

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
    final accent = paper
        ? Colors.black
        : (correct ? coral : Theme.of(context).colorScheme.error);
    return Semantics(
      liveRegion: true,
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
                  correct
                      ? 'Correct'
                      : attempt.isEmpty
                      ? 'Word to remember'
                      : 'Incorrect answer',
                  style: TextStyle(color: accent, fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
          if (correct &&
              WordText.normalize(attempt) != WordText.normalize(answer)) ...[
            const SizedBox(height: 6),
            Text('Saved as “$answer”'),
          ],
          if (!correct) ...[
            const SizedBox(height: 8),
            if (attempt.isNotEmpty)
              Text(
                attempt,
                style: TextStyle(
                  color: accent,
                  decoration: TextDecoration.lineThrough,
                  decorationColor: accent,
                ),
              ),
            Semantics(
              label: 'Correct answer: $answer',
              excludeSemantics: true,
              child: Text(
                answer,
                style: TextStyle(
                  fontFamily: bookFont,
                  fontSize: paper ? 26 : 30,
                  height: 1.2,
                  color: paperInk(context, ink),
                ),
              ),
            ),
            if (!copying) ...[
              const SizedBox(height: 6),
              Text(
                'You’ll practise this word again.',
                style: TextStyle(color: paperInk(context, slate)),
              ),
            ],
          ],
        ],
      ),
    );
  }
}
