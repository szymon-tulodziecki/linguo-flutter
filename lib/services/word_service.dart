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

  /// A failed edit still bumps the revision: the account reloads its snapshot
  /// after a conflict, and word lists must show that snapshot.
  static Future<T> edit<T>(StudyEdit<T> operation) async {
    try {
      return await activeStudy.edit(operation);
    } finally {
      revision.value++;
    }
  }

  static Future<bool> add(CapturedWord word) =>
      edit((store, _) => store.add(word));
  static Future<void> saveReview(CapturedWord reviewed) =>
      edit((store, _) => store.saveReview(reviewed));
  static Future<void> translateSet(
    WordCollection collection,
    SetCopy set,
    String target, {
    required bool duplicate,
  }) async {
    try {
      await translateStudySet(
        activeStudy,
        collection,
        set,
        target,
        duplicate: duplicate,
        translate: TranslationService.translate,
      );
    } finally {
      revision.value++;
    }
  }

  static Future<void> setTranslation(CapturedWord word, String translation) =>
      edit((store, _) => store.update(word, translation: translation));

  static Future<void> remove(CapturedWord word) =>
      edit((store, preferences) async {
        final collection = WordCollection.group(await store.load())
            .where((c) => c.id == word.collectionKey)
            .firstOrNull;
        if (collection != null) {
          await preferences.removeWord(collection, word.identity);
        }
        await store.remove(word);
      });

  /// Adds [word] to the set, or updates the translation of the word with
  /// the same spelling. With [mustBeNew], an existing spelling is refused.
  static Future<void> addToSet(
    WordCollection collection,
    String setId,
    CapturedWord word, {
    required bool mustBeNew,
  }) => edit((store, preferences) async {
    final translation = word.translation;
    final added = await store.add(word);
    if (!added) {
      if (mustBeNew) throw StateError('This word already exists.');
      await store.update(word, translation: translation);
    }
    await preferences.addSetWord(collection, setId, word.identity);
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
