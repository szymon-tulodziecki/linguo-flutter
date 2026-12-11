import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';

import '../data/captured_word.dart';
import '../utils/word_text.dart';
import 'study_account.dart';

class LegacyStudyImport {
  LegacyStudyImport(this.words, this.preferences, this.languages);
  final File words;
  final File preferences;
  final File languages;

  List<File> get _files => [words, preferences, languages];

  static Future<LegacyStudyImport?> find() async {
    final path = (await getApplicationDocumentsDirectory()).path;
    final source = LegacyStudyImport(
      File('$path/library/words.json'),
      File('$path/study-preferences.json'),
      File('$path/language-settings.json'),
    );
    for (final file in source._files) {
      if (await file.exists()) return source;
    }
    return null;
  }

  Future<int> importInto(StudyAccount account) async {
    final records = [
      for (final entry in await _read(words) as List? ?? [])
        CapturedWord.fromJson(entry as Map<String, dynamic>),
    ];
    final valid = records.where((record) => WordText.isValid(record.word));
    final settings = await _read(preferences) as Map<String, dynamic>? ?? {};
    final languageSettings = await _read(languages) as Map? ?? {};
    await account.edit((store, preferences) async {
      for (final record in valid) {
        await store.add(record);
      }
      preferences.restore({
        ...settings,
        'languages': {
          'source': languageSettings['source'],
          'target': languageSettings['target'],
          'books': languageSettings['books'],
        },
      });
    });
    await discard();
    return records.length - valid.length;
  }

  Future<void> discard() async {
    for (final file in _files) {
      if (await file.exists()) await file.delete();
    }
  }

  static Future<Object?> _read(File file) async =>
      await file.exists() ? jsonDecode(await file.readAsString()) : null;
}
