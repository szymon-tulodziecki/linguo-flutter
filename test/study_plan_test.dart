import 'package:flutter_test/flutter_test.dart';
import 'package:linguo/data/captured_word.dart';
import 'package:linguo/data/learning_path.dart';
import 'package:linguo/data/review_algorithm.dart';
import 'package:linguo/data/study_plan.dart';
import 'package:linguo/data/study_rhythm.dart';
import 'package:linguo/services/review_scheduler.dart';
import 'package:linguo/utils/day.dart';

final now = DateTime(2026, 12, 20, 18);
final today = DateTime(2026, 12, 20);

CapturedWord word(
  String spelling, {
  int dueInDays = 0,
  int reps = 0,
  int order = 0,
  int? reviewedDaysAgo,
  String? translation = 'x',
  ReviewAlgorithm algorithm = ReviewAlgorithm.fsrs,
}) => CapturedWord(
  word: spelling,
  translation: translation,
  sentence: '',
  addedAt: DateTime(2026, 12).add(Duration(minutes: order)),
  due: now.add(Duration(days: dueInDays)),
  reps: reps,
  fsrsState: reps == 0 ? 1 : 2,
  stability: reps == 0 ? null : 5,
  difficulty: reps == 0 ? null : 5,
  lastReview: reviewedDaysAgo == null
      ? null
      : now.subtract(Duration(days: reviewedDaysAgo)),
  algorithm: algorithm,
);

LearningPath pathOf(
  List<CapturedWord> words, {
  int every = 1,
  int newWords = 20,
}) => LearningPath.of(
  words,
  rhythm: StudyRhythm(every: every, newWords: newWords),
);

StudyPlan plan(
  List<CapturedWord> words, {
  int every = 1,
  int newWords = 20,
  int days = 31,
  DateTime? at,
}) => StudyPlan.forecast(
  pathOf(words, every: every, newWords: newWords),
  now: at ?? now,
  until: daysAfter(dayOf(at ?? now), days),
  review: ReviewScheduler.expected,
);

List<String> spelled(PlannedDay? day) => [...?day?.words.map((w) => w.word)];

List<int> offsets(StudyPlan plan) => [
  for (final day in plan.days.keys)
    DateTime.utc(
      day.year,
      day.month,
      day.day,
    ).difference(DateTime.utc(today.year, today.month, today.day)).inDays,
];

void main() {
  test('reviews come first, then new words in the order they were read', () {
    final planned = plan([
      word('third', order: 3),
      word('first', order: 1),
      word('recent', reps: 2, dueInDays: -1, reviewedDaysAgo: 4),
      word('second', order: 2),
      word('oldest', reps: 2, dueInDays: -5, reviewedDaysAgo: 9),
    ]);
    final first = planned.days[today]!;
    expect(spelled(first), ['oldest', 'recent', 'first', 'second', 'third']);
    expect((first.reviews, first.fresh), (2, 3));
  });

  test('each session brings its new words until the book runs out', () {
    final planned = plan([
      for (var i = 0; i < 25; i++) word('word$i', order: i),
    ], newWords: 10);
    expect(planned.days.values.map((day) => day.fresh).take(4), [10, 10, 5, 0]);
  });

  test('a session holds 50 words and reviews go before new ones', () {
    final planned = plan([
      for (var i = 0; i < 52; i++)
        word('w$i', reps: 1, dueInDays: -60 + i, reviewedDaysAgo: 62),
      word('new', order: 99),
    ]);
    expect(spelled(planned.days[today]), [for (var i = 0; i < 50; i++) 'w$i']);
    expect(
      spelled(planned.days[daysAfter(today, 1)]),
      containsAll(['w50', 'w51', 'new']),
    );
  });

  for (final every in StudyRhythm.everyChoices) {
    test('sessions come every $every days', () {
      final planned = plan(
        [for (var i = 0; i < 200; i++) word('word$i', order: i)],
        every: every,
        newWords: 5,
        days: 12,
      );
      expect(offsets(planned), [for (var d = 0; d <= 12; d += every) d]);
    });
  }

  test('the rhythm counts from the last practised day', () {
    final words = [
      word('done', reps: 2, dueInDays: -1, reviewedDaysAgo: 1),
      word('new', order: 1),
    ];
    expect(offsets(plan(words, every: 3)).first, 2);
    expect(
      StudyPlan.wordsFor(today, pathOf(words, every: 3), now: now),
      isEmpty,
    );
  });

  test('a skipped session moves to today', () {
    final words = [word('late', reps: 2, dueInDays: -9, reviewedDaysAgo: 20)];
    expect(offsets(plan(words, every: 3)).first, 0);
  });

  test('a started session keeps the day until its words are done', () {
    var words = [for (var i = 0; i < 8; i++) word('word$i', order: i)];
    CapturedWord answered(CapturedWord word) =>
        ReviewScheduler.grade(word, true, at: now);
    words = [...words.take(2).map(answered), ...words.skip(2)];
    final left = plan(words, every: 2, newWords: 5);
    expect(spelled(left.days[today]), ['word2', 'word3', 'word4']);
    words = [...words.take(5).map(answered), ...words.skip(5)];
    final finished = plan(words, every: 2, newWords: 5);
    expect(offsets(finished).first, 2);
  });

  test('words practised today return tomorrow at the earliest', () {
    final practised = ReviewScheduler.grade(word('done'), true, at: now);
    expect(practised.due.difference(now), const Duration(minutes: 10));
    final words = [practised, word('a', order: 1), word('b', order: 2)];
    final planned = plan(words);
    expect(spelled(planned.days[today]), ['a', 'b']);
    expect(spelled(planned.days[daysAfter(today, 1)]), contains('done'));
    expect(
      StudyPlan.wordsFor(today, pathOf(words), now: now).map((w) => w.word),
      ['a', 'b'],
    );
  });

  test('the chosen algorithm alone decides the planned days', () {
    final captured = word('whale');
    final fsrs = plan([captured]);
    final sm2 = plan([captured.scheduledBy(ReviewAlgorithm.sm2)]);
    expect(offsets(sm2), [0, 1, 7, 22]);
    expect(offsets(fsrs).take(2), [0, 1]);
    expect(offsets(fsrs), isNot(offsets(sm2)));
    final back = plan([
      captured
          .scheduledBy(ReviewAlgorithm.sm2)
          .scheduledBy(ReviewAlgorithm.fsrs),
    ]);
    expect(offsets(back), offsets(fsrs));
  });

  test('both algorithms learn from every answer', () {
    var fsrs = word('whale');
    var sm2 = word('whale', algorithm: ReviewAlgorithm.sm2);
    for (final (day, known) in [(0, true), (1, false), (2, true), (3, true)]) {
      final at = now.add(Duration(days: day));
      fsrs = ReviewScheduler.grade(fsrs, known, at: at);
      sm2 = ReviewScheduler.grade(sm2, known, at: at);
    }
    expect(sm2.reps, fsrs.reps);
    expect(sm2.sm2Card.due, fsrs.sm2Card.due);
    expect(sm2.sm2Card.interval, fsrs.sm2Card.interval);
    expect(sm2.fsrsState, fsrs.fsrsState);
    expect(sm2.stability, fsrs.stability);
  });

  test('SM-2 counts an answer on the review day, whatever the hour', () {
    final evening = DateTime(2026, 12, 20, 22);
    final first = ReviewScheduler.grade(
      word('whale', algorithm: ReviewAlgorithm.sm2),
      true,
      at: evening,
    );
    final nextMorning = DateTime(2026, 12, 21, 7);
    final second = ReviewScheduler.grade(first, true, at: nextMorning);
    expect(second.sm2Card.interval, 6);
    expect(second.studyDay, DateTime(2026, 12, 27));
  });

  test('words without a translation are not planned', () {
    expect(plan([word('whale', translation: null)]).days, isEmpty);
  });

  for (final start in [27, 28]) {
    test('the plan keeps whole days when the clocks change, $start March', () {
      final at = DateTime(2027, 3, start, 12);
      final planned = plan([
        word('whale', algorithm: ReviewAlgorithm.sm2),
      ], at: at);
      expect(planned.days.keys, [
        for (final after in [0, 1, 7, 22]) DateTime(2027, 3, start + after),
      ]);
    });
  }
}
