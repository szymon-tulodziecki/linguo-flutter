import 'dart:math';

import 'captured_word.dart';

const _wrongOptions = 3;

List<String> quizOptions(
  CapturedWord card,
  List<CapturedWord> words,
  Random random,
) {
  final answer = card.word;
  String lemmaOf(CapturedWord word) => word.lemma?.toLowerCase() ?? word.word;
  final candidates =
      words
          .where(
            (word) =>
                word.hasTranslation &&
                word.sourceLanguage == card.sourceLanguage &&
                word.targetLanguage == card.targetLanguage &&
                word.word != answer,
          )
          .toList()
        ..shuffle(random);
  final unrelated = candidates.where(
    (word) =>
        lemmaOf(word) != lemmaOf(card) &&
        word.translation!.trim() != card.translation!.trim(),
  );
  final others = unrelated.isEmpty ? candidates : unrelated;
  bool matches(CapturedWord word) =>
      card.partOfSpeech != null && word.partOfSpeech == card.partOfSpeech;
  final wrong = {
    for (final word in others.where(matches)) word.word,
    for (final word in others) word.word,
  };
  return [answer, ...wrong.take(_wrongOptions)]..shuffle(random);
}
