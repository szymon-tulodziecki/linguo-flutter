const sm2StartingEase = 2.5;

class Sm2Card {
  const Sm2Card({
    required this.due,
    this.ease = sm2StartingEase,
    this.interval = 0,
    this.repetitions = 0,
  });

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
    final next = switch (repetitions) {
      0 => 1,
      1 => 6,
      _ => (interval * ease).round(),
    };
    return Sm2Card(
      due: now.add(Duration(days: next)),
      ease: ease,
      interval: next,
      repetitions: repetitions + 1,
    );
  }
}
