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
  test('a miss then a hit keeps the lapse on the record', () {
    final start = fresh();

    final missed = ReviewScheduler.grade(start, false);
    final recovered = ReviewScheduler.grade(missed, true);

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
