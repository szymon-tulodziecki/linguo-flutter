import 'package:flutter_test/flutter_test.dart';
import 'package:linguo/data/captured_word.dart';
import 'package:linguo/data/review_algorithm.dart';
import 'package:linguo/services/review_scheduler.dart';
import 'package:linguo/utils/day.dart';

final start = DateTime(2026, 12, 1, 18);

CapturedWord fresh(ReviewAlgorithm algorithm) => CapturedWord(
  word: 'ship',
  translation: 'statek',
  sentence: '',
  addedAt: start,
  due: start,
).scheduledBy(algorithm);

CapturedWord answer(
  CapturedWord word,
  int day, {
  bool known = true,
  int minute = 0,
}) {
  final at = DateTime(2026, 12, 1 + day, 18, minute);
  return known
      ? ReviewScheduler.expected(word, at)
      : ReviewScheduler.grade(word, false, at: at);
}

int plannedDay(CapturedWord word) => word.studyDayNumber - dayNumber(start);

void main() {
  for (final (algorithm, due, halfway, early, onTime, late) in [
    (ReviewAlgorithm.sm2, 22, 14, 8, 38, 38),
    (ReviewAlgorithm.fsrs, 28, 17, 46, 67, 82),
  ]) {
    group(algorithm.label, () {
      late CapturedWord known;
      setUp(() {
        known = fresh(algorithm);
        for (final day in [0, 1, 7]) {
          expect(plannedDay(known), day);
          known = answer(known, day);
        }
      });

      int daysUntilNext(int day, {bool right = true}) =>
          plannedDay(answer(known, day, known: right)) - day;

      test('the answer after three on time follows the documented example', () {
        expect(plannedDay(known), due);
        expect(daysUntilNext(halfway), early);
        expect(daysUntilNext(due), onTime);
        expect(daysUntilNext(due + 10), late);
        for (final day in [halfway, due, due + 10]) {
          expect(daysUntilNext(day, right: false), 1);
        }
      });

      test('answers on the same day follow the documented example', () {
        final once = answer(fresh(algorithm), 0);
        final twice = answer(once, 0, minute: 5);
        final thrice = answer(twice, 0, minute: 10);
        final fsrs = algorithm == ReviewAlgorithm.fsrs;
        expect(plannedDay(once), 1);
        expect(plannedDay(twice), fsrs ? 4 : 1);
        expect(plannedDay(thrice), fsrs ? 4 : 1);
        final missed = answer(fresh(algorithm), 0, known: false);
        expect(plannedDay(answer(missed, 0, minute: 5)), 1);
        final forgotten = answer(known, due, known: false);
        expect(
          plannedDay(answer(forgotten, due, minute: 5)) - due,
          fsrs ? 3 : 1,
        );
      });
    });
  }
}
