import 'package:material_ui/material_ui.dart';

import '../../data/captured_word.dart';
import '../../data/typing_hint.dart';
import '../../theme/app_theme.dart';
import '../../theme/eink_theme.dart';
import '../../utils/sentence_text.dart';
import '../sentence_span.dart';
import 'example_label.dart';

const _shortSentence = 70;

class TypingContext extends StatelessWidget {
  const TypingContext({
    super.key,
    required this.word,
    required this.compact,
    required this.short,
    required this.answered,
    required this.copying,
  });
  final CapturedWord word;
  final bool compact, short, answered, copying;

  @override
  Widget build(BuildContext context) {
    final cramped = short && (!answered || copying);
    final style = TextStyle(
      fontFamily: bookFont,
      fontSize: compact ? 17 : 20,
      height: 1.4,
      color: paperInk(context, ink),
    );
    final sentence = _sentence(context, style, cramped);
    final translated = cramped ? null : word.sentenceTranslation;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (sentence != null) ...[
          SizedBox(height: compact ? 6 : 12),
          Text.rich(sentence, textAlign: TextAlign.center),
        ],
        if (translated != null) ...[
          SizedBox(height: compact ? 4 : 8),
          Text.rich(
            markedSentenceSpan(
              context,
              translated,
              style.copyWith(fontSize: compact ? 14 : 16),
            ),
            textAlign: TextAlign.center,
          ),
        ],
        if (sentence != null && !cramped) ..._source(context),
      ],
    );
  }

  List<Widget> _source(BuildContext context) {
    if (word.studySentence != word.sentence) {
      return const [ExampleLabel(textAlign: TextAlign.center)];
    }
    final title = word.bookTitle;
    if (!answered || title == null) return const [];
    return [
      const SizedBox(height: 6),
      Text(
        title,
        textAlign: TextAlign.center,
        style: TextStyle(fontSize: 13, color: paperInk(context, slate)),
      ),
    ];
  }

  TextSpan? _sentence(BuildContext context, TextStyle style, bool cramped) {
    final length = cramped ? _shortSentence : null;
    if (!answered) {
      final hint = typingSentence(word, maxLength: length);
      return hint == null ? null : markedSentenceSpan(context, hint, style);
    }
    final sentence = word.studySentence;
    if (sentence == null) return null;
    return sentenceSpan(
      context,
      length == null ? sentence : excerptAround(sentence, word.word, length),
      word.word,
      style,
    );
  }
}
