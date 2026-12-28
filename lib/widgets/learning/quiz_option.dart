import 'package:material_ui/material_ui.dart';

import '../../data/captured_word.dart';
import '../../theme/app_theme.dart';
import '../../theme/eink_theme.dart';
import 'answer_verdict.dart';
import 'listen_button.dart';

class QuizOption extends StatelessWidget {
  const QuizOption({
    super.key,
    required this.option,
    required this.word,
    required this.verdict,
    required this.onChosen,
  });

  final String option;
  final CapturedWord word;
  final bool? verdict;
  final VoidCallback? onChosen;

  bool get _isAnswer => verdict ?? false;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Stack(
      alignment: AlignmentDirectional.centerEnd,
      children: [
        SizedBox(width: double.infinity, child: _button(context)),
        if (_isAnswer)
          Padding(
            padding: const EdgeInsetsDirectional.only(end: 4),
            child: ListenButton(word: word),
          ),
      ],
    ),
  );

  Widget _button(BuildContext context) => OutlinedButton.icon(
    style: OutlinedButton.styleFrom(
      alignment: AlignmentDirectional.centerStart,
      disabledForegroundColor: paperInk(context, ink),
      backgroundColor: isEink(context) ? Colors.white : glassFill,
      side: verdict == null
          ? null
          : BorderSide(color: answerAccent(context, _isAnswer), width: 2),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),
    onPressed: onChosen,
    icon: verdict == null
        ? const Icon(Icons.radio_button_unchecked)
        : AnswerMark(
            correct: _isAnswer,
            size: 24,
            semanticLabel: _isAnswer ? 'Correct answer' : 'Your answer',
          ),
    label: Padding(
      padding: EdgeInsetsDirectional.only(end: _isAnswer ? 40 : 0),
      child: Text(option),
    ),
  );
}
