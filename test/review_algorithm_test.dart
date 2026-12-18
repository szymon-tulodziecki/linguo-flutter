import 'package:flutter_test/flutter_test.dart';
import 'package:linguo/data/captured_word.dart';
import 'package:linguo/data/review_algorithm.dart';
import 'package:linguo/data/sm2_card.dart';
import 'package:linguo/data/study_word_row.dart';
import 'package:linguo/services/review_scheduler.dart';
import 'package:linguo/services/study_account.dart';

void main() {
  final now = DateTime(2026, 12, 1, 9);

  test('SM-2 grows the interval on recall and restarts after a lapse', () {
    var card = Sm2Card(due: now);
    final intervals = <int>[];
    for (var i = 0; i < 4; i++) {
      card = card.graded(true, now);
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

  test(
    'a review advances both algorithms; the active one sets the due date',
    () {
      final word = CapturedWord(
        word: 'apple',
        translation: 'jabłko',
        sentence: '',
        addedAt: now,
        due: now,
      );
      var graded = word;
      for (var i = 0; i < 3; i++) {
        graded = ReviewScheduler.grade(graded, true, at: now);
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
    },
  );

  test('a word never reviewed under SM-2 keeps its FSRS due date', () {
    final word = CapturedWord(
      word: 'pear',
      sentence: '',
      addedAt: now,
      due: now.add(const Duration(days: 3)),
    ).scheduledBy(ReviewAlgorithm.sm2);
    expect(word.due, now.add(const Duration(days: 3)));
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
}
