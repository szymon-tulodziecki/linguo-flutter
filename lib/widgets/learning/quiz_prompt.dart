import 'package:material_ui/material_ui.dart';

import '../../data/captured_word.dart';
import '../../theme/app_theme.dart';
import '../../theme/eink_theme.dart';
import '../language_pair.dart';
import '../sentence_span.dart';
import 'example_label.dart';

class QuizPrompt extends StatelessWidget {
  const QuizPrompt({super.key, required this.word, required this.inContext});
  final CapturedWord word;
  final bool inContext;

  @override
  Widget build(BuildContext context) {
    final sentence = inContext ? word.studySentence : null;
    return Material(
      color: isEink(context) ? Colors.white : glassFill,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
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
            Text(
              word.word,
              style: TextStyle(
                fontFamily: bookFont,
                fontSize: 32,
                color: paperInk(context, ink),
              ),
            ),
            if (sentence != null) ...[
              const SizedBox(height: 12),
              Text.rich(
                sentenceSpan(
                  context,
                  sentence,
                  word.word,
                  TextStyle(
                    fontFamily: bookFont,
                    fontSize: 18,
                    height: 1.5,
                    color: paperInk(context, ink),
                  ),
                  shown: '_____',
                ),
              ),
              if (sentence != word.sentence) const ExampleLabel(),
            ],
          ],
        ),
      ),
    );
  }
}
