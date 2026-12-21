import 'package:flutter_test/flutter_test.dart';
import 'package:linguo/data/captured_word.dart';
import 'package:linguo/services/review_scheduler.dart';

CapturedWord fresh() => CapturedWord(
  word: 'skiff',
  sentence: 'He fished alone in a skiff.',
  translation: 'łódka',
  addedAt: DateTime.now(),
  due: DateTime.now(),
);

void main() {
  test(
    'FSRS graduates learning, adapts later reviews and relearns a lapse',
    () {
      final now = DateTime.utc(2026, 9, 11);
      final initial = fresh().copyWith(fsrsDue: now);
      final first = ReviewScheduler.grade(initial, true, at: now);
      expect(first.fsrsState, 1);
      expect(first.due.toUtc(), now.add(const Duration(minutes: 10)));
      expect(ReviewScheduler.grade(first, true, at: first.due), same(first));
      final tomorrow = now.add(const Duration(days: 1));
      final graduated = ReviewScheduler.grade(first, true, at: tomorrow);
      expect(graduated.fsrsState, 2);
      expect(
        graduated.due.isAfter(first.due.add(const Duration(hours: 12))),
        isTrue,
      );
      final remembered = ReviewScheduler.grade(
        graduated,
        true,
        at: graduated.due,
      );
      final forgotten = ReviewScheduler.grade(
        graduated,
        false,
        at: graduated.due,
      );
      expect(remembered.fsrsState, 2);
      expect(forgotten.fsrsState, 3);
      expect(forgotten.due.isBefore(remembered.due), isTrue);
      expect(forgotten.stability, lessThan(remembered.stability!));
      expect(forgotten.lapses, 1);
      final recovered = ReviewScheduler.grade(
        forgotten,
        true,
        at: forgotten.due.add(const Duration(days: 1)),
      );
      expect(recovered.fsrsState, 2);
      expect(recovered.lapses, 1);
      expect(recovered.reps, 4);
    },
  );

  test('a miss then a hit keeps the lapse on the record', () {
    final start = fresh();

    final missed = ReviewScheduler.grade(start, false);
    final recovered = ReviewScheduler.grade(
      missed,
      true,
      at: DateTime.now().add(const Duration(days: 1)),
    );

    expect(missed.lapses, 1);
    expect(recovered.lapses, 1, reason: 'the lapse survives the recovery');
    expect(recovered.reps, 2, reason: 'both answers counted');
  });

  test('grading the pre-miss copy would erase the lapse', () {
    final start = fresh();

    final missed = ReviewScheduler.grade(start, false);
    final fromStaleCopy = ReviewScheduler.grade(start, true);

    expect(missed.lapses, 1);
    expect(fromStaleCopy.lapses, 0, reason: 'this is the bug being guarded');
    expect(fromStaleCopy.reps, 1);
  });
}
