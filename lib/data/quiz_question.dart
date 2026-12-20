import 'dart:math';

import 'captured_word.dart';

const _wrongOptions = 3;

bool _samePair(CapturedWord a, CapturedWord b) =>
    a.sourceLanguage == b.sourceLanguage &&
    a.targetLanguage == b.targetLanguage;

bool _sameMeaning(CapturedWord a, CapturedWord b) =>
    a.translation!.trim() == b.translation!.trim();

bool quizFits(List<CapturedWord> words) {
  final ready = words.where((word) => word.hasTranslation).toList();
  return ready.every(
    (card) => ready.any(
      (other) =>
          _samePair(card, other) &&
          other.word != card.word &&
          !_sameMeaning(card, other),
    ),
  );
}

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
                _samePair(card, word) &&
                word.word != answer,
          )
          .toList()
        ..shuffle(random);
  final distinct = candidates.where((word) => !_sameMeaning(card, word));
  final unrelated = distinct.where((word) => lemmaOf(word) != lemmaOf(card));
  final others = unrelated.isNotEmpty
      ? unrelated
      : distinct.isNotEmpty
      ? distinct
      : candidates;
  bool matches(CapturedWord word) =>
      card.partOfSpeech != null && word.partOfSpeech == card.partOfSpeech;
  final wrong = {
    for (final word in others.where(matches)) word.word,
    for (final word in others) word.word,
  };
  return [answer, ...wrong.take(_wrongOptions)]..shuffle(random);
}
