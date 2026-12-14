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

  String get _verdict {
    if (correct) return 'Correct';
    return attempt.isEmpty ? 'Word to remember' : 'Incorrect answer';
  }

  Color _accent(BuildContext context, bool paper) {
    if (paper) return Colors.black;
    return correct ? coral : Theme.of(context).colorScheme.error;
  }

  @override
  Widget build(BuildContext context) {
    final paper = isEink(context);
    final accent = _accent(context, paper);
    return Semantics(
      liveRegion: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: paper ? Colors.white : accent,
                  border: paper ? Border.all(width: 2) : null,
                ),
                child: Icon(
                  correct ? Icons.check_rounded : Icons.close_rounded,
                  size: 22,
                  color: paper ? Colors.black : Colors.white,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  _verdict,
                  style: TextStyle(
                    fontFamily: bookFont,
                    fontSize: 22,
                    color: accent,
                  ),
                ),
              ),
            ],
          ),
          if (correct) ...[
            const SizedBox(height: 10),
            Text(
              answer,
              style: TextStyle(
                fontFamily: bookFont,
                fontSize: paper ? 26 : 30,
                height: 1.2,
                color: paperInk(context, ink),
              ),
            ),
            if (WordText.normalize(attempt) != WordText.normalize(answer))
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  'Saved as “$answer”',
                  style: TextStyle(color: paperInk(context, slate)),
                ),
              ),
          ],
          if (!correct) ..._correction(context, paper, accent),
        ],
      ),
    );
  }

  List<Widget> _correction(BuildContext context, bool paper, Color accent) => [
    const SizedBox(height: 10),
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
  ];
}
