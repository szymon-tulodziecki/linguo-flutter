import 'package:flutter_test/flutter_test.dart';
import 'package:linguo/data/captured_word.dart';
import 'package:linguo/data/collection_options.dart';
import 'package:linguo/data/set_catalog.dart';
import 'package:linguo/data/set_translation.dart';
import 'package:linguo/data/vocabulary.dart';
import 'package:linguo/data/word_collection.dart';

CapturedWord word(
  String spelling, {
  String? translation,
  String target = 'pl',
  int second = 0,
}) => CapturedWord(
  word: spelling,
  translation: translation,
  sentence: '',
  bookId: 'book',
  bookTitle: 'A book',
  targetLanguage: target,
  addedAt: DateTime(2026, 1, 1, 0, 0, second),
  due: DateTime(2026),
);

void main() {
  group('Vocabulary', () {
    test('adds a word once and refuses phrases', () {
      final (once, added) = Vocabulary([]).withAdded(word('read'));
      final (twice, addedAgain) = once.withAdded(word('read'));
      expect(added, isTrue);
      expect(addedAgain, isFalse);
      expect(twice.words, hasLength(1));
      expect(
        () => once.withAdded(word('two words')),
        throwsA(isA<FormatException>()),
      );
    });

    test('a set entry updates the translation of an existing spelling', () {
      final vocabulary = Vocabulary([word('read', translation: 'czytać')]);
      final updated = vocabulary.withSetEntry(
        word('read', translation: ' przeczytać '),
        mustBeNew: false,
      );
      expect(updated.words.single.translation, 'przeczytać');
      expect(
        () => vocabulary.withSetEntry(word('read'), mustBeNew: true),
        throwsStateError,
      );
    });

    test('translations fill only missing ones and append new words', () {
      final vocabulary = Vocabulary([
        word('read', translation: 'czytać'),
        word('write'),
      ]);
      final next = vocabulary.withTranslations([
        word('read', translation: 'other'),
        word('write', translation: 'pisać'),
        word('speak', translation: 'mówić'),
      ]);
      expect(next.words.map((w) => w.translation), [
        'czytać',
        'pisać',
        'mówić',
      ]);
    });

    test('a review of a removed word is refused', () {
      expect(() => Vocabulary([]).withReview(word('read')), throwsStateError);
    });

    test('renaming a book and removing a collection touch only that book', () {
      final other = word('read').copyWith(bookId: 'other');
      final vocabulary = Vocabulary([word('read'), other]);
      expect(
        vocabulary.withBookRenamed('book', 'new').words.map((w) => w.bookId),
        ['new', 'other'],
      );
      expect(vocabulary.withoutCollection(word('read').collectionKey).words, [
        other,
      ]);
    });
  });

  test('a set entry patches a local collection like storage does', () {
    final collection = WordCollection.group([
      word('read', translation: 'czytać'),
    ]).single;
    expect(
      collection
          .withSetEntry(word('read', translation: 'przeczytać'))
          .words
          .single
          .translation,
      'przeczytać',
    );
    expect(collection.withSetEntry(word('write')).words, hasLength(2));
  });

  group('set translation', () {
    final saved = [
      word('read', translation: 'czytać'),
      word('write', translation: 'pisać', second: 1),
      word('read', translation: 'lesen', target: 'de'),
    ];
    final set = SetCopy(
      id: 'set',
      title: 'Verbs',
      words: [saved[0].identity, saved[1].identity, 'missing'],
    );

    test('reuses translated words and plans the rest', () {
      final plan = planSetTranslation(saved, set, 'de', DateTime(2026, 2));
      expect(plan.map((p) => (p.word.word, p.reused)), [
        ('read', true),
        ('write', false),
      ]);
      expect(plan.last.word.targetLanguage, 'de');
      expect(plan.last.word.translation, isNull);
    });

    test('refuses a set without saved words', () {
      expect(
        () => planSetTranslation(
          saved,
          const SetCopy(id: 'x', title: 'X', words: ['missing']),
          'de',
          DateTime(2026),
        ),
        throwsStateError,
      );
    });

    test('moves the set unless it is duplicated', () {
      final source = WordCollection.find(saved, saved[0].collectionKey)!;
      final destination = WordCollection.find(saved, saved[2].collectionKey)!;
      final translated = translatedSetCopy(set, [saved[2]], duplicate: false);
      Map<String, CollectionOptions> apply({required bool duplicate}) =>
          optionsWithTranslatedSet(
            (_) => const CollectionOptions(),
            source: source,
            sourceSetId: 'batch-1',
            destination: destination,
            translated: translated,
            duplicate: duplicate,
          );
      final moved = apply(duplicate: false);
      expect(moved.keys, {destination.id, source.id});
      expect(moved[source.id]!.setsFor(source), isEmpty);
      expect(apply(duplicate: true).keys, {destination.id});
      expect(
        translatedSetCopy(set, [saved[2]], duplicate: true).title,
        'Verbs · copy',
      );
    });
  });

  test('the catalogue counts matching sets and their saved words', () {
    final words = [word('read'), word('write', second: 1)];
    final entries = buildCatalog(
      words,
      sort: SetSort.recent,
      optionsFor: (_) => const CollectionOptions(size: 5),
      query: '',
    );
    expect(matchingSetCount(entries), 1);
    final entry = entries.single;
    expect(entry.wordCount(entry.sets.single), 2);
    expect(
      entry.wordCount(
        SetCopy(id: 'x', title: 'X', words: [words.first.identity, 'gone']),
      ),
      1,
    );
    expect(
      buildCatalog(
        words,
        sort: SetSort.recent,
        optionsFor: (_) => const CollectionOptions(),
        query: 'nothing',
      ),
      isEmpty,
    );
  });
}
