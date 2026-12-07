import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:linguo/services/legacy_study_import.dart';
import 'package:linguo/services/study_account.dart';

void main() {
  test(
    'a legacy import leaves out phrases and deletes the device files',
    () async {
      final directory = await Directory.systemTemp.createTemp('linguo-legacy-');
      addTearDown(() => directory.delete(recursive: true));
      final words = File('${directory.path}/words.json');
      final preferences = File('${directory.path}/study-preferences.json');
      final languages = File('${directory.path}/language-settings.json');
      await words.writeAsString(
        jsonEncode([
          {'word': 'skiff', 'sentence': '', 'addedAt': '2026-01-01T00:00:00'},
          {
            'word': 'ice cream',
            'sentence': '',
            'addedAt': '2026-01-01T00:00:00',
          },
        ]),
      );
      await preferences.writeAsString(jsonEncode({'einkMode': true}));
      await languages.writeAsString(
        jsonEncode({
          'source': 'en',
          'target': 'de',
          'books': {'book': 'fr'},
        }),
      );
      final account = StudyAccount.inMemory();

      final skipped = await LegacyStudyImport(
        words,
        preferences,
        languages,
      ).importInto(account);

      expect(skipped, 1);
      expect(account.words.map((word) => word.word), ['skiff']);
      expect(account.preferences.einkMode, isTrue);
      expect(account.preferences.targetLanguage, 'de');
      expect(account.preferences.selectionFor('book'), 'fr');
      for (final file in [words, preferences, languages]) {
        expect(await file.exists(), isFalse, reason: '${file.path} remains');
      }
    },
  );
}
