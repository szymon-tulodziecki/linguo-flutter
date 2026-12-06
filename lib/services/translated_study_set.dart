import '../data/captured_word.dart';
import '../data/collection_options.dart';
import '../data/word_collection.dart';
import 'study_preferences.dart';
import 'word_store.dart';
import 'translation_service.dart';

Future<void> saveTranslatedStudySet(
  WordCollection source,
  SetCopy set,
  String target, {
  required bool duplicate,
  required WordStore store,
  required StudyPreferences preferences,
  required Future<String> Function(String, String, String) translate,
}) async {
  final saved = {for (final word in await store.load()) word.identity: word};
  final members = set.words
      .map((identity) => saved[identity])
      .whereType<CapturedWord>();
  if (members.isEmpty) throw StateError('The set has no words to translate.');
  final translated = <CapturedWord>[];
  final now = DateTime.now();
  for (final original in members) {
    final word = CapturedWord(
      word: original.word,
      sentence: original.sentence,
      bookId: original.bookId,
      bookTitle: original.bookTitle,
      sourceLanguage: original.sourceLanguage,
      targetLanguage: target,
      due: now,
      addedAt: now,
      autoBatch: false,
    );
    final existing = saved[word.identity];
    if (existing != null && existing.hasTranslation) {
      translated.add(existing);
      continue;
    }
    try {
      final result = await translate(word.word, word.sourceLanguage, target);
      TranslationService.validateTranslation(word.word, result);
      translated.add(
        word.copyWith(
          translation: result.trim().isEmpty ? null : result.trim(),
        ),
      );
    } on MissingTranslation {
      translated.add(word);
    }
  }
  final words = await store.saveTranslations(translated);
  final destination = WordCollection.group(
    words,
  ).firstWhere((collection) => collection.id == translated.first.collectionKey);
  await preferences.storeTranslatedSet(
    source,
    set.id,
    destination,
    SetCopy(
      id: now.microsecondsSinceEpoch.toString(),
      title: duplicate ? '${set.title} · copy' : set.title,
      words: translated.map((word) => word.identity).toList(),
    ),
    duplicate: duplicate,
  );
}
