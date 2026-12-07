import 'package:flutter/foundation.dart';

import '../data/captured_word.dart';
import '../data/collection_options.dart';
import '../data/word_collection.dart';
import 'study_account.dart';
import 'study_preferences.dart';

import 'translated_study_set.dart';
import 'translation_service.dart';

class WordService {
  static final revision = ValueNotifier<int>(0);
  static Future<List<CapturedWord>> load() async => activeStudy.words;

  static Future<T> edit<T>(StudyEdit<T> operation) async {
    final result = await activeStudy.edit(operation);
    revision.value++;
    return result;
  }

  static Future<bool> add(CapturedWord word) =>
      edit((store, _) => store.add(word));
  static Future<void> update(CapturedWord word) =>
      edit((store, _) => store.update(word));
  static Future<void> translateSet(
    WordCollection collection,
    SetCopy set,
    String target, {
    required bool duplicate,
  }) => edit(
    (store, preferences) => saveTranslatedStudySet(
      collection,
      set,
      target,
      duplicate: duplicate,
      store: store,
      preferences: preferences,
      translate: TranslationService.translate,
    ),
  );

  static Future<void> setTranslation(CapturedWord word, String translation) =>
      edit((store, _) => store.update(word, translation: translation));

  static Future<void> remove(CapturedWord word) =>
      edit((store, preferences) async {
        final collection = WordCollection.group(await store.load())
            .where((c) => c.id == word.collectionKey)
            .firstOrNull;
        if (collection != null) {
          await preferences.editSets(
            collection,
            (sets) => [
              for (final set in sets)
                SetCopy(
                  id: set.id,
                  title: set.title,
                  words: set.words.where((id) => id != word.identity).toList(),
                ),
            ],
          );
        }
        await store.remove(word);
      });

  static Future<void> removeCollection(String id) =>
      edit((store, preferences) async {
        await store.removeCollection(id);
        await preferences.forgetCollection(id);
      });

  static Future<Set<String>> savedKeys() async =>
      (await load()).map((w) => w.key).toSet();
  static Future<List<CapturedWord>> due() async =>
      (await load()).where((w) => w.isDue && w.hasTranslation).toList();
}
