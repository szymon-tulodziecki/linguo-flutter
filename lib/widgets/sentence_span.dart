import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';
import '../theme/eink_theme.dart';
import '../utils/sentence_text.dart';

TextSpan sentenceSpan(
  BuildContext context,
  String sentence,
  String word,
  TextStyle style, {
  String? shown,
}) => _span(
  context,
  sentence,
  occurrencesOf(word, sentence),
  style,
  (match) => shown ?? match.group(0)!,
);

TextSpan markedSentenceSpan(
  BuildContext context,
  String marked,
  TextStyle style,
) => _span(
  context,
  marked,
  RegExp(r'\*([^*]+)\*').allMatches(marked),
  style,
  (match) => match.group(1)!,
);

TextSpan _span(
  BuildContext context,
  String text,
  Iterable<Match> matches,
  TextStyle style,
  String Function(Match) shown,
) {
  final highlight = TextStyle(
    fontWeight: FontWeight.w700,
    backgroundColor: wordMarkColor(context),
    decoration: isEink(context) ? TextDecoration.underline : null,
    decorationThickness: isEink(context) ? 2 : null,
  );
  final spans = <InlineSpan>[];
  var end = 0;
  for (final match in matches) {
    spans
      ..add(TextSpan(text: text.substring(end, match.start)))
      ..add(TextSpan(text: shown(match), style: highlight));
    end = match.end;
  }
  spans.add(TextSpan(text: text.substring(end)));
  return TextSpan(style: style, children: spans);
}
