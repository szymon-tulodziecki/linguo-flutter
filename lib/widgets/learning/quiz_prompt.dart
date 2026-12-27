import 'package:material_ui/material_ui.dart';

import '../../data/captured_word.dart';
import '../../data/typing_hint.dart';
import '../../theme/app_theme.dart';
import '../../theme/eink_theme.dart';
import '../language_pair.dart';
import '../sentence_span.dart';
import 'example_label.dart';

String? quizSentence(CapturedWord word, {required bool inContext}) =>
    inContext ? typingSentence(word) : null;

class QuizPrompt extends StatelessWidget {
  const QuizPrompt({
    super.key,
    required this.word,
    required this.inContext,
    this.answered = false,
  });
  final CapturedWord word;
  final bool inContext;
  final bool answered;

  @override
  Widget build(BuildContext context) {
    final sentence = quizSentence(word, inContext: inContext);
    return Material(
      color: isEink(context) ? Colors.white : glassFill,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(cardRadius),
        side: BorderSide(color: paperInk(context, rule)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            LanguagePair(
              source: word.sourceLanguage,
              target: word.targetLanguage,
            ),
            const SizedBox(height: 12),
            if (sentence == null)
              Text(
                word.translation!,
                style: TextStyle(
                  fontFamily: bookFont,
                  fontSize: 32,
                  color: paperInk(context, ink),
                ),
              )
            else ...[
              Text.rich(_sentence(context, sentence)),
              if (word.studySentence != word.sentence) const ExampleLabel(),
            ],
          ],
        ),
      ),
    );
  }

  TextSpan _sentence(BuildContext context, String marked) {
    final style = TextStyle(
      fontFamily: bookFont,
      fontSize: 22,
      height: 1.45,
      color: paperInk(context, ink),
    );
    final original = word.studySentence;
    return answered && original != null
        ? sentenceSpan(context, original.replaceAll('*', ''), word.word, style)
        : markedSentenceSpan(context, marked, style);
  }
}
