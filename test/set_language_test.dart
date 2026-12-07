import 'dart:io';

import 'package:linguo/services/study_account.dart';
import 'package:linguo/services/translation_service.dart';

import 'package:flutter_test/flutter_test.dart';
import 'package:linguo/data/captured_word.dart';
import 'package:linguo/data/word_collection.dart';
import 'package:linguo/services/study_preferences.dart';
import 'package:linguo/services/translated_study_set.dart';

void main() {
  test(
    'unresolved words stay editable and a service failure rolls back the move',
    () async {
      final account = StudyAccount.inMemory();
      await account.edit((store, _) async {
        for (final term in ['hotel', 'read', 'missing']) {
          await store.add(
            CapturedWord(
              word: term,
              sentence: '',
              bookId: 'book',
              addedAt: DateTime(2026),
              due: DateTime(2026),
            ),
          );
        }
      });
      final source = WordCollection.group(account.words).single;
      final set = account.preferences
          .collection(source.id)
          .setsFor(source)
          .single;
      Future<void> move(
        Future<String> Function(String, String, String) translate,
      ) => translateStudySet(
        account,
        source,
        set,
        'de',
        duplicate: false,
        translate: translate,
      );
      await expectLater(
        move((_, _, _) async => throw const HttpException('Unavailable')),
        throwsA(isA<HttpException>()),
      );
      expect(account.words.length, 3);
      expect(
        account.preferences.collection(source.id).setsFor(source).single.id,
        set.id,
      );
      await move(
        (term, _, _) async => switch (term) {
          'missing' => throw const MissingTranslation('No translation found.'),
          'read' => 'lesen',
          _ => term,
        },
      );
      final target = WordCollection.group(account.words)
          .singleWhere((group) => group.id != source.id);
      expect(
        account.preferences.collection(target.id).setsFor(target).single.words,
        hasLength(3),
      );
      expect(
        target.words.where((word) => word.hasTranslation).single.translation,
        'lesen',
      );
    },
  );

  for (final duplicate in [true, false]) {
    test(
      'a translated ${duplicate ? "copy" : "set"} retains the collection language pair after reopening',
      () async {
        final account = StudyAccount.inMemory();
        final original = CapturedWord(
          word: 'read',
          sentence: 'I read.',
          bookId: 'book',
          bookTitle: 'Book',
          translation: 'czytać',
          addedAt: DateTime(2026),
          due: DateTime(2026),
          reps: 5,
        );
        await account.edit((store, _) => store.add(original));
        final source = WordCollection.group(account.words).single;
        final set = account.preferences
            .collection(source.id)
            .setsFor(source)
            .single;
        await translateStudySet(
          account,
          source,
          set,
          'de',
          duplicate: duplicate,
          translate: (word, from, to) async {
            expect([word, from, to], ['read', 'en', 'de']);
            return 'lesen';
          },
        );
        final restored = StudyPreferences()
          ..restore(account.preferences.toJson());
        addTearDown(restored.dispose);
        final records = account.words;
        final destination = WordCollection.group(records).firstWhere(
          (collection) => collection.words.first.targetLanguage == 'de',
        );
        final translated = restored
            .collection(destination.id)
            .setsFor(destination)
            .single;
        expect(translated.words, [destination.words.single.identity]);
        expect(destination.words.single.translation, 'lesen');
        expect(destination.words.single.reps, 0);
        expect(
          records.firstWhere((word) => word.identity == original.identity).reps,
          5,
        );
        expect(
          restored.collection(source.id).setsFor(source).length,
          duplicate ? 1 : 0,
        );
      },
    );
  }
}
