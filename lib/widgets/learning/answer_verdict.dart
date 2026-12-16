import 'package:material_ui/material_ui.dart';

import '../../theme/app_theme.dart';
import '../../theme/eink_theme.dart';

Color answerAccent(BuildContext context, bool correct) {
  if (isEink(context)) return Colors.black;
  return correct ? coral : Theme.of(context).colorScheme.error;
}

class AnswerMark extends StatelessWidget {
  const AnswerMark({
    super.key,
    required this.correct,
    this.size = 32,
    this.semanticLabel,
  });

  final bool correct;
  final double size;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final accent = answerAccent(context, correct);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: accent, width: 2),
      ),
      child: Icon(
        correct ? Icons.check_rounded : Icons.close_rounded,
        size: size * .62,
        semanticLabel: semanticLabel,
        color: accent,
      ),
    );
  }
}

class AnswerVerdict extends StatelessWidget {
  const AnswerVerdict({super.key, required this.correct, required this.label});

  final bool correct;
  final String label;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      AnswerMark(correct: correct),
      const SizedBox(width: 10),
      Flexible(
        child: Text(
          label,
          style: TextStyle(
            fontFamily: bookFont,
            fontSize: 22,
            color: answerAccent(context, correct),
          ),
        ),
      ),
    ],
  );
}
