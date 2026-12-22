import 'package:flutter_test/flutter_test.dart';
import 'package:linguo/data/captured_word.dart';
import 'package:linguo/data/collection_options.dart';
import 'package:linguo/data/review_mode.dart';
import 'package:linguo/data/trash.dart';
import 'package:linguo/data/word_collection.dart';
import 'package:linguo/services/review_scheduler.dart';
import 'package:linguo/services/study.dart';
import 'package:linguo/services/study_account.dart';
import 'package:linguo/services/study_preferences.dart';

List<CapturedWord> captured(int count) => [
  for (var i = 0; i < count; i++)
    CapturedWord(
      word: 'word${'x' * i}',
      translation: 'słowo${'y' * i}',
      sentence: '',
      bookTitle: 'Moby-Dick',
      addedAt: DateTime(2026, 12, 1, 0, i),
      due: DateTime(2026, 12),
    ),
];

void main() {
  late Study study;

  Future<void> fill(StudyAccount account, int count) async {
    study = Study(account);
    addTearDown(study.close);
    await study.account.edit((store, _) async {
      for (final word in captured(count)) {
        await store.add(word);
      }
    });
  }

  WordCollection book() => WordCollection.group(study.account.words).single;
  List<SetCopy> sets() =>
      study.preferences.collection(book().id).setsFor(book());
  List<TrashItem> trash({DateTime? now}) => trashOf(
    words: study.account.words,
    removedWords: study.account.removedWords,
    removedSets: study.preferences.removedSets,
    now: now ?? DateTime.now(),
  );
  Set<String> scheduled() {
    final path = study.preferences.path(study.account.words);
    return {
      for (final word in [...path.started, ...path.fresh]) word.word,
    };
  }

  group('words', () {
    test(
      'a removed word leaves Scheduled and returns with its history',
      () async {
        await fill(StudyAccount.inMemory(), 25);
        final word = study.account.words[3];
        await study.words.saveReview(
          ReviewScheduler.grade(word, true),
          ReviewMode.quiz,
        );
        final before = [for (final set in sets()) set.words];

        await study.words.trash(word);
        expect(study.account.words, hasLength(24));
        expect(scheduled(), isNot(contains(word.word)));
        expect(trash().single.title, word.word);

        await study.words.restore(study.account.removedWords.single);
        expect(trash(), isEmpty);
        expect(scheduled(), contains(word.word));
        expect([for (final set in sets()) set.words], before);
        expect(
          study.account.words.singleWhere((w) => w.word == word.word).reps,
          1,
        );
      },
    );

    test('saving a removed word again restores it', () async {
      await fill(StudyAccount.inMemory(), 3);
      final word = study.account.words.first;
      await study.words.saveReview(
        ReviewScheduler.grade(word, true),
        ReviewMode.quiz,
      );
      await study.words.trash(word);
      expect(await study.words.add(word), isTrue);
      expect(study.account.removedWords, isEmpty);
      expect(study.account.words.first.reps, 1);
    });

    test('undoing a capture deletes only a word never practised', () async {
      await fill(StudyAccount.inMemory(), 2);
      final [fresh, practised] = study.account.words;
      await study.words.saveReview(
        ReviewScheduler.grade(practised, true),
        ReviewMode.quiz,
      );
      await study.words.undoCapture(fresh);
      await study.words.undoCapture(practised);
      expect(study.account.words, isEmpty);
      expect(study.account.removedWords.single.word, practised.word);
    });

    test('undoing a capture puts a restored word back in the trash', () async {
      await fill(StudyAccount.inMemory(), 1);
      final word = study.account.words.single;
      await study.words.trash(word);
      final captured = CapturedWord(
        word: word.word,
        sentence: '',
        bookTitle: word.bookTitle,
        addedAt: DateTime.now(),
        due: DateTime.now(),
      );
      await study.words.add(captured);
      await study.words.undoCapture(captured);
      expect(study.account.words, isEmpty);
      expect(study.account.removedWords.single.translation, word.translation);
    });

    test('a restored word finds its set even when sets were edited', () async {
      await fill(StudyAccount.inMemory(), 25);
      final word = study.account.words[3];
      await study.words.trash(word);
      expect(
        [for (final set in sets()) book().select(set.words).length],
        [19, 5],
      );
      await study.preferences.renameSet(book(), 'batch-1', 'Mine');
      await study.words.restore(study.account.removedWords.single);
      expect(sets().first.words[3], word.identity);
    });

    test('a removed word added to another set stays only there', () async {
      await fill(StudyAccount.inMemory(), 25);
      final word = study.account.words.first;
      await study.words.trash(word);
      await study.words.addToSet(book(), 'batch-2', word, mustBeNew: false);
      expect(
        [
          for (final set in sets())
            if (set.words.contains(word.identity)) set.id,
        ],
        ['batch-2'],
      );
    });

    test('Words per set does not count words in the trash', () async {
      await fill(StudyAccount.inMemory(), 20);
      for (final word in study.account.words.take(5).toList()) {
        await study.words.trash(word);
      }
      await study.preferences.setWordsPerSet(5, study.account.words);
      expect(
        [for (final set in sets()) book().select(set.words).length],
        [5, 5, 5],
      );
      final word = study.account.removedWords.first;
      await study.words.restore(word);
      expect(sets().first.words, contains(word.identity));
    });
  });

  group('sets', () {
    test('a translated set leaves its words in the trash a way back', () async {
      await fill(StudyAccount.inMemory(), 3);
      final word = study.account.words.first;
      await study.words.trash(word);
      final source = book();
      final german = CapturedWord(
        word: 'wort',
        translation: 'Wort',
        sentence: '',
        bookTitle: 'Moby-Dick',
        targetLanguage: 'de',
        addedAt: DateTime(2026, 12),
        due: DateTime(2026, 12),
      );
      await study.words.add(german);
      await study.preferences.storeTranslatedSet(
        source,
        'batch-1',
        WordCollection.find(study.account.words, german.collectionKey)!,
        SetCopy(id: 'german', title: 'Set 1', words: [german.identity]),
        duplicate: false,
      );
      await study.words.restore(study.account.removedWords.single);
      final kept = WordCollection.find(study.account.words, source.id)!;
      final restored = study.preferences.collection(source.id).setsFor(kept);
      expect(restored.single.words, [word.identity]);
    });

    test('a restored set comes back to its place with its words', () async {
      await fill(StudyAccount.inMemory(), 45);
      final before = sets();
      await study.preferences.deleteSet(book(), 'batch-1');
      expect(scheduled(), hasLength(25));
      expect(study.account.words, hasLength(45));
      expect(
        trash().single.detail(DateTime.now()),
        contains('Set of 20 words'),
      );

      await study.preferences.restoreSet(book(), 'batch-1');
      expect(trash(), isEmpty);
      expect(scheduled(), hasLength(45));
      expect(
        [for (final set in sets()) set.id],
        [for (final set in before) set.id],
      );
      expect(sets().first.words, before.first.words);
    });

    test('a new set never takes the id of a set in the trash', () async {
      await fill(StudyAccount.inMemory(), 20);
      await study.preferences.deleteSet(book(), 'batch-1');
      await study.words.add(
        CapturedWord(
          word: 'later',
          translation: 'później',
          sentence: '',
          bookTitle: 'Moby-Dick',
          addedAt: DateTime(2026, 12, 2),
          due: DateTime(2026, 12, 2),
        ),
      );
      expect(sets().single.id, 'batch-2');
      await study.preferences.setWordsPerSet(10, study.account.words);
      expect(sets().map((set) => set.id), isNot(contains('batch-1')));
      await study.preferences.restoreSet(book(), 'batch-1');
      expect(sets(), hasLength(2));
    });
  });

  test('the trash counts days down and drops what is older', () async {
    await fill(StudyAccount.inMemory(), 2);
    await study.words.trash(study.account.words.first);
    final now = DateTime.now();
    expect(trash().single.daysLeft(now), 7);
    expect(trash(now: now.add(const Duration(days: 6))), hasLength(1));
    expect(trash(now: now.add(const Duration(days: 8))), isEmpty);
  });
}
