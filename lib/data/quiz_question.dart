import 'dart:math';

import 'captured_word.dart';

const _wrongOptions = 3;

List<String> quizOptions(
  CapturedWord card,
  List<CapturedWord> words,
  Random random,
) {
  final answer = card.translation!;
  String lemmaOf(CapturedWord word) => word.lemma?.toLowerCase() ?? word.word;
  final candidates =
      words
          .where(
            (word) =>
                word.hasTranslation &&
                word.sourceLanguage == card.sourceLanguage &&
                word.targetLanguage == card.targetLanguage &&
                word.translation != answer,
          )
          .toList()
        ..shuffle(random);
  final unrelated = candidates.where(
    (word) => word.word != card.word && lemmaOf(word) != lemmaOf(card),
  );
  final others = unrelated.isEmpty ? candidates : unrelated;
  bool matches(CapturedWord word) =>
      card.partOfSpeech != null && word.partOfSpeech == card.partOfSpeech;
  final wrong = {
    for (final word in others.where(matches)) word.translation!,
    for (final word in others) word.translation!,
  };
  return [answer, ...wrong.take(_wrongOptions)]..shuffle(random);
}
