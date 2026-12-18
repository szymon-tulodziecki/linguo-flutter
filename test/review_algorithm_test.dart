import 'package:flutter_test/flutter_test.dart';
import 'package:linguo/data/captured_word.dart';
import 'package:linguo/data/review_algorithm.dart';
import 'package:linguo/data/sm2_card.dart';
import 'package:linguo/data/study_word_row.dart';
import 'package:linguo/services/review_scheduler.dart';
import 'package:linguo/services/study.dart';
import 'package:linguo/services/study_account.dart';

void main() {
  final now = DateTime(2026, 12, 1, 9);

  test('SM-2 grows the interval on recall and restarts after a lapse', () {
    var card = Sm2Card(due: now);
    final intervals = <int>[];
    for (var i = 0; i < 4; i++) {
      card = card.graded(true, card.due);
      intervals.add(card.interval);
    }
    expect(intervals, [1, 6, 15, 38]);
    expect(card.repetitions, 4);
    final lapsed = card.graded(false, now);
    expect(lapsed.interval, 1);
    expect(lapsed.repetitions, 0);
    expect(lapsed.ease, sm2StartingEase);
    expect(lapsed.due, now.add(const Duration(days: 1)));
  });

  test('a correct answer before the SM-2 date keeps the interval', () {
    final card = Sm2Card(due: now).graded(true, now);
    final repeated = card.graded(true, now.add(const Duration(minutes: 2)));
    expect(repeated.interval, 1);
    expect(repeated.repetitions, 1);
    expect(repeated.due, card.due);
    final forgotten = card.graded(false, now.add(const Duration(minutes: 3)));
    expect(forgotten.interval, 1);
    expect(forgotten.repetitions, 0);
  });

  test('a long run of correct answers stays within the interval cap', () {
    var card = Sm2Card(due: now);
    for (var i = 0; i < 40; i++) {
      card = card.graded(true, card.due);
    }
    expect(card.interval, sm2MaxInterval);
    expect(card.due.year, lessThan(10000));
  });

  test('a word reviewed only under FSRS continues its schedule in SM-2', () {
    final word = CapturedWord(
      word: 'pear',
      translation: 'gruszka',
      sentence: '',
      addedAt: now.subtract(const Duration(days: 200)),
      due: now.add(const Duration(days: 60)),
      lastReview: now.subtract(const Duration(days: 30)),
      reps: 6,
      fsrsState: 2,
      stability: 90,
      difficulty: 5,
    );
    final sm2 = word.scheduledBy(ReviewAlgorithm.sm2);
    expect(sm2.due, word.fsrsDue);
    expect(sm2.sm2Card.interval, 90);
    expect(sm2.state, WordState.known);
    expect(word.state, WordState.known);
    final next = ReviewScheduler.grade(sm2, true, at: sm2.due);
    expect(next.sm2Card.interval, 225);
    final early = ReviewScheduler.grade(sm2, true, at: now);
    expect(early.sm2Card.due, word.fsrsDue);
  });

  test('a review advances both algorithms; the active one sets the date', () {
    final word = CapturedWord(
      word: 'apple',
      translation: 'jabłko',
      sentence: '',
      addedAt: now,
      due: now,
    );
    var graded = word;
    for (var i = 0; i < 3; i++) {
      graded = ReviewScheduler.grade(graded, true, at: graded.sm2Card.due);
    }
    expect(graded.sm2Card.interval, 15);
    expect(graded.due, graded.fsrsDue);
    final sm2 = graded.scheduledBy(ReviewAlgorithm.sm2);
    expect(sm2.due, graded.sm2Card.due);
    expect(sm2.scheduledBy(ReviewAlgorithm.fsrs).due, graded.fsrsDue);
    expect(sm2.toRow(), graded.toRow());
    final restored = studyWordFromRow({
      ...sm2.toRow(),
      'added_at': now.toUtc().toIso8601String(),
    });
    expect(restored.sm2Card.interval, 15);
    expect(restored.sm2Card.due, graded.sm2Card.due);
  });

  test('a new word keeps its FSRS due date under SM-2', () {
    final word = CapturedWord(
      word: 'pear',
      sentence: '',
      addedAt: now,
      due: now.add(const Duration(days: 3)),
    ).scheduledBy(ReviewAlgorithm.sm2);
    expect(word.due, now.add(const Duration(days: 3)));
    expect(word.state, WordState.fresh);
    expect(word.toRow()['sm2_due'], isNull);
  });

  test('switching the algorithm reschedules every loaded word', () async {
    final account = StudyAccount.inMemory();
    final word = ReviewScheduler.grade(
      CapturedWord(word: 'fig', sentence: '', addedAt: now, due: now),
      true,
      at: now,
    );
    await account.edit((store, _) => store.add(word));
    expect(account.words.single.due, word.fsrsDue);
    await account.preferences.setReviewAlgorithm(ReviewAlgorithm.sm2);
    expect(account.preferences.reviewAlgorithm, ReviewAlgorithm.sm2);
    expect(account.words.single.due, word.sm2Card.due);
    await account.preferences.setReviewAlgorithm(ReviewAlgorithm.fsrs);
    expect(account.words.single.due, word.fsrsDue);
  });

  test('switching the algorithm refreshes the word views', () async {
    final study = Study(StudyAccount.inMemory());
    addTearDown(study.close);
    final revision = study.words.revision.value;
    await study.preferences.setQuizInContext(false);
    expect(study.words.revision.value, revision);
    await study.preferences.setReviewAlgorithm(ReviewAlgorithm.sm2);
    expect(study.words.revision.value, revision + 1);
  });
}
