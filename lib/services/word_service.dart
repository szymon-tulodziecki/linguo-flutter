import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

import '../data/captured_word.dart';
import 'word_store.dart';
import '../data/collection_options.dart';
import 'translated_study_set.dart';
import 'translation_service.dart';
import 'study_preferences.dart';
import '../data/word_collection.dart';

class WordService {
  static final revision = ValueNotifier<int>(0);
  static WordStore? _instance;

  static Future<WordStore> _store() async {
    final docs = await getApplicationDocumentsDirectory();
    return _instance ??= WordStore(File('${docs.path}/library/words.json'));
  }

  static Future<List<CapturedWord>> load() async {
    try {
      return await (await _store()).load();
    } catch (_) {
      return [];
    }
  }

  static Future<bool> add(CapturedWord word) async {
    final added = await (await _store()).add(word);
    if (added) revision.value++;
    return added;
  }

  static Future<void> update(CapturedWord word) async {
    await (await _store()).update(word);
    revision.value++;
  }

  static Future<void> setTranslation(
    CapturedWord word,
    String translation,
  ) async {
    await (await _store()).update(word, translation: translation);
    revision.value++;
  }

  static Future<void> remove(CapturedWord word) async {
    final store = await _store();
    final collection = WordCollection.group(await store.load())
        .where((c) => c.id == word.collectionKey)
        .firstOrNull;
    if (collection != null) {
      // Freeze current batches before deleting a word can shift their boundaries.
      await studyPreferences.editSets(collection, (sets) => sets);
    }
    await store.remove(word);
    revision.value++;
  }

  static Future<void> translateSet(
    WordCollection collection,
    SetCopy set,
    String target, {
    required bool duplicate,
  }) async {
    await saveTranslatedStudySet(
      collection,
      set,
      target,
      duplicate: duplicate,
      store: await _store(),
      preferences: studyPreferences,
      translate: TranslationService.translate,
    );
    revision.value++;
  }

  static Future<Set<String>> savedKeys() async =>
      (await load()).map((w) => w.key).toSet();
  static Future<List<CapturedWord>> due() async =>
      (await load()).where((w) => w.isDue && w.hasTranslation).toList();
}
