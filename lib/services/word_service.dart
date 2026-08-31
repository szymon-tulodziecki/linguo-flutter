import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

import '../data/captured_word.dart';

class WordService {
  static final revision = ValueNotifier<int>(0);

  static Future<File> _file() async {
    final docs = await getApplicationDocumentsDirectory();
    final dir = Directory('${docs.path}/library');
    if (!dir.existsSync()) dir.createSync(recursive: true);
    return File('${dir.path}/words.json');
  }

  static Future<List<CapturedWord>> load() async {
    try {
      final file = await _file();
      if (!file.existsSync()) return [];
      final raw = jsonDecode(await file.readAsString()) as List<dynamic>;
      return raw
          .map((e) => CapturedWord.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (_) {
      return [];
    }
  }

  static Future<void> _save(List<CapturedWord> words) async {
    final file = await _file();
    await file.writeAsString(jsonEncode(words.map((w) => w.toJson()).toList()));
    revision.value++;
  }

  static Future<bool> add(CapturedWord word) async {
    final words = await load();
    if (words.any((w) => w.key == word.key)) return false;
    words.add(word);
    await _save(words);
    return true;
  }

  static Future<void> update(CapturedWord word) async {
    final words = await load();
    final i = words.indexWhere((w) => w.key == word.key);
    if (i == -1) return;
    words[i] = word;
    await _save(words);
  }

  static Future<void> remove(CapturedWord word) async {
    final words = await load();
    words.removeWhere((w) => w.key == word.key);
    await _save(words);
  }

  static Future<Set<String>> savedKeys() async =>
      (await load()).map((w) => w.key).toSet();

  static Future<List<CapturedWord>> due() async =>
      (await load()).where((w) => w.isDue).toList();
}
