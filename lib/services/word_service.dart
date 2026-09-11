import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

import '../data/captured_word.dart';
import 'word_store.dart';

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
    await (await _store()).remove(word);
    revision.value++;
  }

  static Future<Set<String>> savedKeys() async =>
      (await load()).map((w) => w.key).toSet();
  static Future<List<CapturedWord>> due() async =>
      (await load()).where((w) => w.isDue && w.hasTranslation).toList();
}
