import 'package:material_ui/material_ui.dart';

import '../../data/captured_word.dart';
import '../../theme/app_theme.dart';
import '../../theme/eink_theme.dart';
import '../../utils/word_text.dart';
import 'answer_verdict.dart';
import 'listen_button.dart';

class TypingFeedback extends StatelessWidget {
  const TypingFeedback({
    super.key,
    required this.correct,
    required this.word,
    required this.attempt,
    required this.copying,
  });
  final bool correct, copying;
  final CapturedWord word;
  final String attempt;

  String get answer => word.word;

  String get _verdict {
    if (correct) return 'Correct';
    return attempt.isEmpty ? 'Word to remember' : 'Incorrect answer';
  }

  @override
  Widget build(BuildContext context) {
    final paper = isEink(context);
    final accent = answerAccent(context, correct);
    return Semantics(
      liveRegion: true,
      child: Column(
        children: [
          AnswerVerdict(correct: correct, label: _verdict),
          if (correct &&
              WordText.normalize(attempt) != WordText.normalize(answer))
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: ListenBeside(
                word: word,
                child: Text(
                  'Saved as “$answer”',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: paperInk(context, slate)),
                ),
              ),
            ),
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
        textAlign: TextAlign.center,
        style: TextStyle(
          color: accent,
          decoration: TextDecoration.lineThrough,
          decorationColor: accent,
        ),
      ),
    ListenBeside(
      word: word,
      child: Semantics(
        label: 'Correct answer: $answer',
        excludeSemantics: true,
        child: Text(
          answer,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontFamily: bookFont,
            fontSize: paper ? 26 : 30,
            height: 1.2,
            color: paperInk(context, ink),
          ),
        ),
      ),
    ),
    if (!copying) ...[
      const SizedBox(height: 6),
      Text(
        'You’ll practise this word again.',
        textAlign: TextAlign.center,
        style: TextStyle(color: paperInk(context, slate)),
      ),
    ],
  ];
}
