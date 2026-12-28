import '../utils/word_text.dart';
import 'captured_word.dart';
import 'context_card.dart';
import 'recaptured_word.dart';
import 'study_word_row.dart';

class Vocabulary {
  Vocabulary(Iterable<CapturedWord> words) : words = List.unmodifiable(words);

  final List<CapturedWord> words;

  List<CapturedWord> get kept => [
    for (final word in words)
      if (word.removedAt == null) word,
  ];

  CapturedWord? find(String identity) {
    for (final word in words) {
      if (word.identity == identity) return word;
    }
    return null;
  }

  bool holdsOnlyCapture(CapturedWord captured) {
    final saved = find(captured.identity);
    return saved != null &&
        saved.reps == 0 &&
        saved.addedAt.isAtSameMomentAs(captured.addedAt);
  }

  (Vocabulary, bool) withAdded(CapturedWord word) {
    if (!WordText.isValid(word.word)) {
      throw const FormatException('Select a single word.');
    }
    if (find(word.identity) case final saved?) {
      return saved.removedAt == null
          ? (this, false)
          : (_withRecaptured(saved, word), true);
    }
    return (Vocabulary([...words, word]), true);
  }

  Vocabulary _withRecaptured(CapturedWord saved, CapturedWord captured) =>
      Vocabulary([
        for (final item in words)
          item.identity == saved.identity ? saved.recapturedAs(captured) : item,
      ]);

  Vocabulary withSetEntry(CapturedWord word, {required bool mustBeNew}) {
    final (added, isNew) = withAdded(word);
    if (find(word.identity) == null) return added;
    if (mustBeNew && !isNew) throw StateError('This word already exists.');
    return added.withUpdated(word, translation: word.translation);
  }

  Vocabulary withRemoval(CapturedWord word, DateTime? at) => Vocabulary([
    for (final item in words)
      item.identity == word.identity
          ? item.copyWith(removedAt: () => at)
          : item,
  ]);

  Vocabulary withTranslations(List<CapturedWord> translations) {
    final byIdentity = {for (final word in words) word.identity: word};
    for (final translation in translations) {
      final existing = byIdentity[translation.identity];
      if (existing == null) {
        byIdentity[translation.identity] = translation;
      } else {
        final kept = existing.copyWith(removedAt: () => null);
        byIdentity[translation.identity] = existing.hasTranslation
            ? kept
            : kept.copyWith(
                translation: translation.translation,
                translationSource: translation.translationSource,
              );
      }
    }
    return Vocabulary(byIdentity.values);
  }

  Vocabulary withContextCards(Map<String, ContextCard> cards) => Vocabulary([
    for (final word in words)
      if (cards[word.captureKey] case final card? when word.awaitsContext)
        card.applyTo(word)
      else
        word,
  ]);

  Vocabulary withSuggestion(CapturedWord suggested) => Vocabulary([
    for (final word in words)
      if (word.captureKey == suggested.captureKey)
        word.copyWith(
          translation: suggested.translation,
          translationSource: suggested.translationSource,
          lemma: suggested.lemma,
          partOfSpeech: suggested.partOfSpeech,
          studySentence: () => suggested.studySentence,
          sentenceTranslation: () => suggested.sentenceTranslation,
        )
      else
        word,
  ]);

  Vocabulary withWordTranslation(String captureKey, String translation) =>
      Vocabulary([
        for (final word in words)
          if (word.captureKey == captureKey && word.needsTranslation)
            word.copyWith(
              translation: translation,
              translationSource: TranslationSource.word,
            )
          else
            word,
      ]);

  Vocabulary withUpdated(CapturedWord word, {String? translation}) =>
      Vocabulary([
        for (final item in words)
          if (item.identity != word.identity)
            item
          else if (translation == null)
            word
          else
            item.withManualTranslation(translation),
      ]);

  Vocabulary withReview(CapturedWord reviewed) {
    final current = find(reviewed.identity);
    if (current == null || current.removedAt != null) {
      throw StateError('This word was removed.');
    }
    if (current.reps >= reviewed.reps) return this;
    return Vocabulary([
      for (final item in words)
        item.identity == reviewed.identity
            ? item.withReviewFrom(reviewed)
            : item,
    ]);
  }

  Vocabulary withoutCollection(String collectionKey) =>
      Vocabulary(words.where((word) => word.collectionKey != collectionKey));

  Vocabulary without(CapturedWord word) =>
      Vocabulary(words.where((item) => item.identity != word.identity));
}

class VocabularyChanges {
  const VocabularyChanges({required this.upserts, required this.deletes});

  factory VocabularyChanges.between(
    List<CapturedWord> before,
    List<CapturedWord> after,
  ) {
    final previous = {
      for (final word in before) word.identity: word.toRow().toString(),
    };
    final remaining = {for (final word in after) word.identity};
    return VocabularyChanges(
      upserts: [
        for (final word in after)
          if (previous[word.identity] != word.toRow().toString()) word,
      ],
      deletes: [
        for (final identity in previous.keys)
          if (!remaining.contains(identity)) identity,
      ],
    );
  }

  final List<CapturedWord> upserts;
  final List<String> deletes;

  bool get isEmpty => upserts.isEmpty && deletes.isEmpty;
}
