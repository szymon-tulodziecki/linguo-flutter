import 'package:flutter_test/flutter_test.dart';
import 'package:linguo/data/captured_word.dart';
import 'package:linguo/data/knowledge.dart';
import 'package:linguo/data/review_algorithm.dart';
import 'package:linguo/data/study_plan.dart';
import 'package:linguo/data/study_rhythm.dart';
import 'package:linguo/data/word_collection.dart';
import 'package:linguo/services/review_scheduler.dart';
import 'package:linguo/services/study_preferences.dart';
import 'package:linguo/utils/day.dart';

final now = DateTime(2026, 12, 20, 12);

CapturedWord word(
  int index, {
  String book = 'Moby-Dick',
  String? translation = 'x',
  String source = 'en',
}) => CapturedWord(
  word:
      'word${String.fromCharCode(97 + index ~/ 26)}'
      '${String.fromCharCode(97 + index % 26)}',
  translation: translation,
  sentence: '',
  bookTitle: book,
  sourceLanguage: source,
  addedAt: DateTime(2026, 12, book == 'Moby-Dick' ? 1 : 2, 0, index),
  due: now,
);

List<CapturedWord> range(
  int from,
  int to, {
  String book = 'Moby-Dick',
  String source = 'en',
}) => [for (var i = from; i < to; i++) word(i, book: book, source: source)];

List<String> spelled(Iterable<CapturedWord> words) => [
  for (final word in words) word.word,
];

CapturedWord answered(CapturedWord word, {int day = 0, bool known = true}) =>
    ReviewScheduler.grade(word, known, at: daysLater(day));

DateTime daysLater(int days) => now.add(Duration(days: days));

void main() {
  late StudyPreferences preferences;
  setUp(() => preferences = StudyPreferences());
  tearDown(() => preferences.dispose());

  WordCollection bookOf(List<CapturedWord> words, [String? title]) =>
      WordCollection.group(words)
          .firstWhere((item) => item.title == (title ?? 'Moby-Dick'));

  List<String> today(List<CapturedWord> words) => spelled(
    StudyPlan.wordsFor(dayOf(now), preferences.path(words), now: now),
  );

  test(
    'new words come from the earliest book until another is chosen',
    () async {
      final words = [...range(0, 30), ...range(30, 60, book: 'Emma')];
      expect(preferences.path(words).book!.title, 'Moby-Dick');
      expect(today(words), spelled(range(0, 10)));
      await preferences.chooseBook(bookOf(words, 'Emma'));
      expect(today(words), spelled(range(30, 40)));
      final restored = StudyPreferences()..restore(preferences.toJson());
      addTearDown(restored.dispose);
      expect(restored.path(words).book!.title, 'Emma');
    },
  );

  test('another book keeps the words already started', () async {
    final words = [
      ...range(0, 3).map((word) => answered(word, day: -5)),
      ...range(3, 9),
      ...range(30, 60, book: 'Emma'),
    ];
    await preferences.chooseBook(bookOf(words, 'Emma'));
    final path = preferences.path(words);
    expect(spelled(path.started), spelled(range(0, 3)));
    expect(path.fresh.every((word) => word.bookTitle == 'Emma'), isTrue);
  });

  test('started words of another language wait for their book', () async {
    final words = [
      ...range(0, 3).map((word) => answered(word, day: -5)),
      ...range(30, 33, book: 'Faust', source: 'de'),
    ];
    await preferences.chooseBook(bookOf(words, 'Faust'));
    expect(preferences.path(words).started, isEmpty);
    await preferences.chooseBook(bookOf(words));
    expect(preferences.path(words).started, hasLength(3));
  });

  test('a word removed from its set leaves the schedule and comes back with '
      'its state', () async {
    final started = answered(word(0), day: -5);
    final words = [started, ...range(1, 30)];
    final book = bookOf(words);
    await preferences.removeSetWord(book, 'batch-1', started.identity);
    expect(preferences.path(words).started, isEmpty);
    await preferences.restoreSetWord(book, 'batch-1', started.identity, 0);
    expect(preferences.path(words).started.single, same(started));
  });

  test('removing a new word lets the queue move on', () async {
    final words = range(0, 30);
    await preferences.removeSetWord(
      bookOf(words),
      'batch-1',
      words.first.identity,
    );
    expect(today(words), spelled(range(1, 11)));
  });

  test(
    'deleting a set takes its words out and keeps the chosen book',
    () async {
      final words = [...range(0, 60), ...range(60, 70, book: 'Emma')];
      final book = bookOf(words);
      await preferences.chooseBook(book);
      await preferences.deleteSet(book, 'batch-1');
      expect(preferences.path(words).book!.title, 'Moby-Dick');
      expect(today(words), spelled(range(20, 30)));
      expect(preferences.currentSet, (collection: book.id, set: 'batch-2'));
    },
  );

  test(
    'without the chosen book new words come from the earliest one',
    () async {
      final words = [...range(0, 20), ...range(20, 40, book: 'Emma')];
      await preferences.chooseBook(bookOf(words, 'Emma'));
      expect(preferences.path(range(0, 20)).book!.title, 'Moby-Dick');
    },
  );

  test('a word in two sets is scheduled once', () async {
    final words = range(0, 5);
    final book = bookOf(words);
    final set = preferences.collection(book.id).setsFor(book).single;
    await preferences.duplicateSet(book, set);
    expect(preferences.path(words).sets, hasLength(2));
    expect(today(words), spelled(words));
  });

  test('resizing sets does not change the schedule', () async {
    final words = [
      ...range(0, 8).map((word) => answered(word, day: -5)),
      ...range(8, 60),
    ];
    final before = today(words);
    await preferences.chooseBook(bookOf(words));
    for (final size in [5, 50]) {
      await preferences.setWordsPerSet(size, words);
      expect(today(words), before);
    }
  });

  test('no words give an empty path', () {
    final path = preferences.path([]);
    expect(path.isEmpty, isTrue);
    expect(StudyPlan.next(path, now: now), isNull);
  });

  test('the rhythm survives a reload and refuses unknown values', () async {
    await preferences.setRhythm(const StudyRhythm(every: 3, newWords: 20));
    final stored = preferences.toJson();
    final restored = StudyPreferences()..restore(stored);
    addTearDown(restored.dispose);
    expect((restored.rhythm.every, restored.rhythm.newWords), (3, 20));
    restored.restore({...stored, 'sessionEvery': 9, 'newWords': 1});
    expect((restored.rhythm.every, restored.rhythm.newWords), (2, 10));
  });

  test('the next session can be practised early', () {
    final words = [...range(0, 10).map(answered), ...range(10, 30)];
    final next = StudyPlan.next(preferences.path(words), now: now)!;
    expect(next.date, dayOf(daysLater(2)));
    expect(next.fresh, 10);
  });

  for (final algorithm in ReviewAlgorithm.values) {
    test('more practice on the same day keeps the plan '
        '(${algorithm.label})', () {
      final words = [
        for (final (index, word) in range(0, 30).indexed)
          index < 10 ? answered(word.scheduledBy(algorithm)) : word,
      ];
      String plan(List<CapturedWord> words) => [
        for (final day in StudyPlan.forecast(
          preferences.path(words),
          now: now,
          until: daysLater(60),
          review: ReviewScheduler.expected,
        ).days.values)
          (day.date, spelled(day.words)),
      ].toString();
      final again = [
        for (final word in words)
          word.reps == 0
              ? word
              : ReviewScheduler.grade(
                  word,
                  false,
                  at: now.add(const Duration(hours: 3)),
                ),
      ];
      expect(plan(again), plan(words));
    });
  }

  group('knowledge', () {
    Knowledge of(List<CapturedWord> words, int day) =>
        Knowledge.of(words, daysLater(day), recall: ReviewScheduler.recall);

    test('starts at zero, rises with answers and fades with time', () {
      final fresh = range(0, 4);
      expect(of(fresh, 0).percent, 0);
      final half = [...fresh.take(2).map(answered), ...fresh.skip(2)];
      expect(of(half, 0).percent, inInclusiveRange(1, 10));
      expect(of(half, 0).started, 2);
      expect(of(half, 30).level, lessThan(of(half, 5).level));
      expect(of([], 0).percent, 0);
    });

    test('one quiz is little, a wrong answer less, spaced answers a lot', () {
      final right = answered(word(0));
      final wrong = ReviewScheduler.grade(word(0), false, at: now);
      expect(of([right], 0).percent, lessThan(15));
      expect(of([wrong], 0).percent, lessThan(of([right], 0).percent));
      var spaced = word(0);
      for (final day in [0, 2, 10, 40]) {
        final before = of([spaced], day).level;
        spaced = ReviewScheduler.grade(spaced, true, at: daysLater(day));
        expect(of([spaced], day).level, greaterThan(before));
      }
      expect(of([spaced], 40).percent, 100);
    });

    test('is the same whichever algorithm plans', () {
      final sm2 = answered(word(0).scheduledBy(ReviewAlgorithm.sm2));
      final fsrs = sm2.scheduledBy(ReviewAlgorithm.fsrs);
      expect(of([sm2], 9).level, of([fsrs], 9).level);
    });

    test('leaves out words without a translation', () {
      final words = [answered(word(0)), word(1, translation: null)];
      expect(of(words, 0).total, 1);
    });
  });
}
