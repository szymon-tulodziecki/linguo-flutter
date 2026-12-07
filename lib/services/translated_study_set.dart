import '../data/captured_word.dart';
import '../data/collection_options.dart';
import '../data/word_collection.dart';
import 'study_account.dart';
import 'study_preferences.dart';
import 'translation_service.dart';

typedef Translate =
    Future<String> Function(String word, String source, String target);

/// Translates before taking the account's edit queue, so slow provider calls
/// never hold back reviews or captures.
Future<void> translateStudySet(
  StudyAccount account,
  WordCollection source,
  SetCopy set,
  String target, {
  required bool duplicate,
  required Translate translate,
}) async {
  final translated = await _translateMembers(
    account.words,
    set,
    target,
    translate,
  );
  await account.edit((store, preferences) async {
    final words = await store.saveTranslations(translated);
    final destination = WordCollection.group(
      words,
    ).firstWhere((collection) => collection.id == translated.first.collectionKey);
    await preferences.storeTranslatedSet(
      source,
      set.id,
      destination,
      SetCopy(
        id: newSetId(),
        title: duplicate ? copyTitle(set.title) : set.title,
        words: translated.map((word) => word.identity).toList(),
      ),
      duplicate: duplicate,
    );
  });
}

Future<List<CapturedWord>> _translateMembers(
  List<CapturedWord> saved,
  SetCopy set,
  String target,
  Translate translate,
) async {
  final byIdentity = {for (final word in saved) word.identity: word};
  final members = set.words
      .map((identity) => byIdentity[identity])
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
    final existing = byIdentity[word.identity];
    if (existing != null && existing.hasTranslation) {
      translated.add(existing);
      continue;
    }
    try {
      final result = await translate(word.word, word.sourceLanguage, target);
      TranslationService.validateTranslation(word.word, result);
      final translation = result.trim();
      translated.add(
        translation.isEmpty ? word : word.copyWith(translation: translation),
      );
    } on MissingTranslation {
      translated.add(word);
    }
  }
  return translated;
}
