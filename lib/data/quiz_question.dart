import 'dart:math';

import 'answer_alphabet.dart';
import 'captured_word.dart';

const _wrongOptions = 3;

bool _samePair(CapturedWord a, CapturedWord b) =>
    a.sourceLanguage == b.sourceLanguage &&
    a.targetLanguage == b.targetLanguage;

bool _sameMeaning(CapturedWord a, CapturedWord b) =>
    a.translation!.trim() == b.translation!.trim();

bool quizFits(
  List<CapturedWord> words, {
  List<CapturedWord> others = const [],
}) {
  final ready = words.where((word) => word.hasTranslation).toList();
  final choices = [...ready, ...others.where((word) => word.hasTranslation)];
  return ready.every(
    (card) => choices.any(
      (other) =>
          _samePair(card, other) &&
          other.word != card.word &&
          !_sameMeaning(card, other),
    ),
  );
}

List<CapturedWord> extraQuizChoices(
  List<CapturedWord> words,
  List<CapturedWord> all,
) => quizFits(words) || words.every(canBeTyped) ? const [] : all;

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
