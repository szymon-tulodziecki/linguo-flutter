import '../utils/day.dart';
import '../utils/plural.dart';
import 'learning_path.dart';
import 'study_plan.dart';

String plannedWords({required int reviews, required int fresh}) => [
  if (reviews > 0) counted(reviews, 'review'),
  if (fresh > 0) counted(fresh, 'new word'),
].join(' and ');

class StudyReminder {
  const StudyReminder({
    required this.at,
    required this.reviews,
    required this.fresh,
    this.afterMissedDay = false,
  });

  static const limit = 14;
  static const horizon = 90;

  final DateTime at;
  final int reviews;
  final int fresh;
  final bool afterMissedDay;

  int get words => reviews + fresh;

  String get title => afterMissedDay
      ? "Yesterday's words are waiting"
      : 'Time to practise ${counted(words, 'word')}';

  String get message => plannedWords(reviews: reviews, fresh: fresh);

  static List<DateTime> times(
    StudyPlan plan, {
    required DateTime now,
    required ClockTime time,
  }) {
    final last = momentOf(daysAfter(dayOf(now), horizon), time);
    return plan.days.keys
        .map((day) => momentOf(day, time))
        .where((at) => at.isAfter(now) && !at.isAfter(last))
        .take(limit)
        .toList();
  }

  static DateTime? timeAfterMissedDay(StudyPlan plan, ClockTime time) {
    final first = plan.days.keys.firstOrNull;
    if (first == null) return null;
    final next = daysAfter(first, 1);
    return plan.days.containsKey(next) ? null : momentOf(next, time);
  }

  static List<StudyReminder> upcoming(
    LearningPath path, {
    required DateTime now,
    required ClockTime time,
    required ExpectedReview review,
  }) {
    final plan = StudyPlan.forecast(
      path,
      now: now,
      until: daysAfter(dayOf(now), horizon),
      review: review,
    );
    final afterMissed = timeAfterMissedDay(plan, time);
    final moments = [...times(plan, now: now, time: time), ?afterMissed]
      ..sort();
    return moments.map((at) {
      final due = PlannedDay(
        dayOf(at),
        StudyPlan.wordsFor(dayOf(at), path, now: now),
      );
      return StudyReminder(
        at: at,
        reviews: due.reviews,
        fresh: due.fresh,
        afterMissedDay: at == afterMissed,
      );
    }).toList();
  }
}
