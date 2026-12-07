import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:linguo/data/captured_word.dart';
import 'package:linguo/data/word_collection.dart';
import 'package:linguo/services/translation_service.dart';
import 'package:linguo/services/word_store.dart';
import 'package:linguo/services/study_preferences.dart';

CapturedWord word(
  int i, {
  String book = 'book',
  String title = 'A book',
  String target = 'pl',
}) => CapturedWord(
  word: 'word$i',
  sentence: '',
  addedAt: DateTime(2026, 1, 1).add(Duration(seconds: i)),
  due: DateTime(2026),
  bookId: book,
  bookTitle: title,
  targetLanguage: target,
);

void main() {
  test(
    'deleting a collection keeps captures from other language pairs and books',
    () async {
      final directory = await Directory.systemTemp.createTemp(
        'delete-collection-',
      );
      addTearDown(() => directory.delete(recursive: true));
      final store = WordStore(File('${directory.path}/words.json'));
      final bookWord = word(1);
      final translated = word(1, target: 'de');
      final otherBook = word(1, book: 'other');
      for (final capture in [bookWord, translated, otherBook]) {
        await store.add(capture);
      }
      await store.removeCollection(bookWord.collectionKey);
      expect((await store.load()).map((entry) => entry.identity), [
        translated.identity,
        otherBook.identity,
      ]);
    },
  );

  test('45 words form 20, 20 and 5; duplicates do not occupy slots', () {
    final words = List.generate(45, word);
    final groups = WordCollection.group([...words, words.first]);
    expect(groups, hasLength(1));
    expect(groups.single.batches.map((b) => b.length), [20, 20, 5]);
    expect(
      groups.single.batches.first.map((w) => w.word),
      words.take(20).map((w) => w.word),
    );
    expect(
      WordCollection.group([...words, word(45)]).single.batches.first
          .map((w) => w.identity),
      groups.single.batches.first.map((w) => w.identity),
    );
  });

  test(
    'merging selected sets persists membership and preserves legacy copies',
    () async {
      final directory = await Directory.systemTemp.createTemp('linguo-merge-');
      addTearDown(() => directory.delete(recursive: true));
      final file = File('${directory.path}/prefs.json');
      final preferences = StudyPreferences(file: file);
      final words = List.generate(45, word);
      final collection = WordCollection.group(words).single;
      preferences.restore({
        'collections': {
          collection.id: {
            'size': 20,
            'copies': [
              {
                'id': 'legacy-copy',
                'title': 'Set 1 · copy 1',
                'words': [words.first.identity],
              },
            ],
          },
        },
      });
      await preferences.mergeSets(collection, 'batch-1', {
        'batch-1',
        'batch-3',
      });
      final restored = StudyPreferences(file: file);
      await restored.load();
      final options = restored.collection(collection.id);
      final sets = options.setsFor(collection);
      expect(sets.map((set) => set.words.length), [25, 20, 1]);
      expect(sets[1].words, words.skip(20).take(20).map((w) => w.identity));
      expect(sets.last.words, [words.first.identity]);
      final updated = WordCollection.group([...words, word(45)]).single;
      expect(options.setsFor(updated).last.words, [word(45).identity]);
      preferences.dispose();
      restored.dispose();
    },
  );

  test(
    'renaming and deleting a set survives reload without regrouping its words',
    () async {
      final directory = await Directory.systemTemp.createTemp(
        'linguo-set-options-',
      );
      addTearDown(() => directory.delete(recursive: true));
      final file = File('${directory.path}/prefs.json');
      final preferences = StudyPreferences(file: file);
      final words = List.generate(21, word);
      final collection = WordCollection.group(words).single;
      await preferences.renameSet(collection, 'batch-2', 'Last chapter');
      await preferences.deleteSet(collection, 'batch-1');
      final restored = StudyPreferences(file: file);
      await restored.load();
      final remaining = restored
          .collection(collection.id)
          .setsFor(collection)
          .single;
      expect(remaining.title, 'Last chapter');
      expect(remaining.words, [words.last.identity]);
      await restored.deleteSet(collection, remaining.id);
      expect(restored.collection(collection.id).setsFor(collection), isEmpty);
      preferences.dispose();
      restored.dispose();
    },
  );

  test(
    'undo restores the removed word at its original position after reload',
    () async {
      final directory = await Directory.systemTemp.createTemp('linguo-undo-');
      addTearDown(() => directory.delete(recursive: true));
      final file = File('${directory.path}/prefs.json');
      final prefs = StudyPreferences(file: file);
      final words = List.generate(21, word);
      final collection = WordCollection.group(words).single;
      final id = words[3].identity;
      await prefs.removeSetWord(collection, 'batch-1', id);
      expect(
        prefs.collection(collection.id).setsFor(collection).first.words,
        isNot(contains(id)),
      );
      await prefs.restoreSetWord(collection, 'batch-1', id, 3);
      final reopened = StudyPreferences(file: file);
      await reopened.load();
      expect(
        reopened.collection(collection.id).setsFor(collection).first.words,
        words.take(20).map((w) => w.identity),
      );
      reopened.dispose();
      prefs.dispose();
    },
  );

  test('same titles and words stay separate by book and language pair', () {
    final groups = WordCollection.group([
      word(0),
      word(0, book: 'other'),
      word(0, target: 'de'),
    ]);
    expect(groups, hasLength(3));
    expect(groups.map((g) => g.id).toSet(), hasLength(3));
  });

  test(
    'legacy records keep their fields and gain the default language pair',
    () {
      final restored = CapturedWord.fromJson({
        'word': ' Skiff ',
        'bookTitle': 'Old book',
      });
      expect(restored.key, 'skiff');
      expect(restored.targetLanguage, 'pl');
      expect(
        CapturedWord.fromJson(restored.toJson()).identity,
        restored.identity,
      );
    },
  );

  test(
    'parallel saves deduplicate and translation preserves review state',
    () async {
      final dir = await Directory.systemTemp.createTemp('linguo-word-store-');
      addTearDown(() => dir.delete(recursive: true));
      final store = WordStore(File('${dir.path}/words.json'));
      final first = word(0);
      final results = await Future.wait([
        store.add(first),
        store.add(first),
        store.add(word(1)),
      ]);
      expect(results, [true, false, true]);
      await store.update(first.copyWith(reps: 3, lapses: 1));
      await store.update(first, translation: ' słowo ');
      final restored = await WordStore(store.file).load();
      expect(restored, hasLength(2));
      expect(restored.first.translation, 'słowo');
      expect(restored.first.reps, 3);
      expect(restored.first.lapses, 1);
    },
  );

  test('a corrupt store is never overwritten by a capture', () async {
    final dir = await Directory.systemTemp.createTemp('linguo-corrupt-store-');
    addTearDown(() => dir.delete(recursive: true));
    final file = File('${dir.path}/words.json');
    await file.writeAsString('invalid');
    await expectLater(WordStore(file).add(word(0)), throwsFormatException);
    expect(await file.readAsString(), 'invalid');
  });

  test('translation errors and quota responses cannot become flashcards', () {
    expect(
      () => TranslationService.parseResponse({'responseStatus': 429}),
      throwsFormatException,
    );
    expect(
      () => TranslationService.parseResponse({
        'responseStatus': 200,
        'quotaFinished': true,
      }),
      throwsFormatException,
    );
    expect(
      TranslationService.parseResponse({
        'responseStatus': 200,
        'responseData': {'translatedText': '{Chleb &amp; masło.;}'},
      }),
      'chleb & masło',
    );
  });
}
