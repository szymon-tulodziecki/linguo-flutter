import 'dart:io';

import 'package:path_provider/path_provider.dart';

import 'study_account.dart';
import 'study_preferences.dart';
import 'word_store.dart';

class LegacyStudyImport {
  LegacyStudyImport(this.words, this.preferences);
  final File words;
  final File preferences;

  static Future<LegacyStudyImport?> find() async {
    final path = (await getApplicationDocumentsDirectory()).path;
    final source = LegacyStudyImport(
      File('$path/library/words.json'),
      File('$path/study-preferences.json'),
    );
    return await source.words.exists() || await source.preferences.exists()
        ? source
        : null;
  }

  Future<void> importInto(StudyAccount account) async {
    final legacy = StudyPreferences(file: preferences);
    try {
      await legacy.load();
      final records = await WordStore(words).load();
      await account.edit((store, settings) async {
        for (final record in records) {
          await store.add(record);
        }
        settings.restore(legacy.toJson());
      });
    } finally {
      legacy.dispose();
    }
    for (final file in [words, preferences]) {
      if (await file.exists()) await file.delete();
    }
  }
}
