import '../data/captured_word.dart';
import '../data/collection_options.dart';
import '../data/set_translation.dart';
import '../data/word_collection.dart';
import 'study_account.dart';
import 'study_preferences.dart';
import 'translation_service.dart';

typedef Translate = Future<String> Function(
  String word,
  String source,
  String target,
);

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
  final translated = [
    for (final planned in planSetTranslation(
      account.words,
      set,
      target,
      DateTime.now(),
    ))
      planned.reused ? planned.word : await _translate(planned.word, translate),
  ];
  await account.edit((store, preferences) async {
    final words = await store.saveTranslations(translated);
    final destination = WordCollection.find(
      words,
      translated.first.collectionKey,
    )!;
    await preferences.storeTranslatedSet(
      source,
      set.id,
      destination,
      translatedSetCopy(set, translated, duplicate: duplicate),
      duplicate: duplicate,
    );
  });
}

Future<CapturedWord> _translate(CapturedWord word, Translate translate) async {
  try {
    final result = await translate(
      word.word,
      word.sourceLanguage,
      word.targetLanguage,
    );
    TranslationService.validateTranslation(word.word, result);
    final translation = result.trim();
    return translation.isEmpty ? word : word.copyWith(translation: translation);
  } on MissingTranslation {
    return word;
  }
}
