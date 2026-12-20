import '../utils/day.dart';

const sm2StartingEase = 2.5;
const sm2MaxInterval = 36500;

class Sm2Card {
  const Sm2Card({
    required this.due,
    this.ease = sm2StartingEase,
    this.interval = 0,
    this.repetitions = 0,
  });

  factory Sm2Card.continuing({
    required DateTime due,
    required DateTime since,
    required int reps,
  }) {
    if (reps == 0) return Sm2Card(due: due);
    final days = due.difference(since).inDays;
    final interval = days < 1 ? 1 : days;
    return Sm2Card(
      due: due,
      interval: interval,
      repetitions: interval < 6 ? 1 : 2,
    );
  }

  final DateTime due;
  final double ease;
  final int interval;
  final int repetitions;

  Sm2Card graded(bool known, DateTime now) {
    if (!known) {
      return Sm2Card(
        due: now.add(const Duration(days: 1)),
        ease: ease,
        interval: 1,
      );
    }
    if (repetitions > 0 && dayOf(now).isBefore(dayOf(due))) return this;
    final grown = switch (repetitions) {
      0 => 1,
      1 => 6,
      _ => (interval * ease).round(),
    };
    final next = grown > sm2MaxInterval ? sm2MaxInterval : grown;
    return Sm2Card(
      due: now.add(Duration(days: next)),
      ease: ease,
      interval: next,
      repetitions: repetitions + 1,
    );
  }
}
