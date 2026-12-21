import 'dart:math';

import '../utils/day.dart';
import 'captured_word.dart';
import 'learning_path.dart';

typedef ExpectedReview = CapturedWord Function(CapturedWord word, DateTime at);

class PlannedDay {
  const PlannedDay(this.date, this.words);

  final DateTime date;
  final List<CapturedWord> words;

  int get fresh => words.where((word) => word.reps == 0).length;
  int get reviews => words.length - fresh;
}

class StudyPlan {
  const StudyPlan._(this.days);

  factory StudyPlan.forecast(
    LearningPath path, {
    required DateTime now,
    required DateTime until,
    required ExpectedReview review,
  }) {
    final today = dayNumber(now);
    final queue = _StudyQueue(path, today: today, from: today);
    final days = <DateTime, PlannedDay>{};
    for (var number = today; number <= dayNumber(until); number++) {
      final planned = queue.take(number);
      if (planned.isEmpty) continue;
      final day = dayNumbered(number);
      days[day] = PlannedDay(day, planned);
      for (final word in planned) {
        queue.add(review(word, DateTime(day.year, day.month, day.day, 12)));
      }
    }
    return StudyPlan._(days);
  }

  static const dayLimit = 50;

  final Map<DateTime, PlannedDay> days;

  DateTime? firstAfter(DateTime day) =>
      days.keys.where((planned) => planned.isAfter(day)).firstOrNull;

  static List<CapturedWord> wordsFor(
    DateTime day,
    LearningPath path, {
    required DateTime now,
  }) {
    final number = dayNumber(day);
    return _StudyQueue(path, today: dayNumber(now), from: number).take(number);
  }
}

class _StudyQueue {
  _StudyQueue(this.path, {required this.today, required this.from}) {
    path.planned.forEach(add);
    path.toRelearn.forEach(add);
  }

  final LearningPath path;
  final int today;
  final int from;
  final _arriving = <int, List<CapturedWord>>{};
  final _carried = <CapturedWord>[];
  final _reviews = <CapturedWord>[];
  final _fresh = <CapturedWord>[];

  void add(CapturedWord word) {
    if (!path.isOwn(word) && !word.toRelearn) return;
    (_arriving[max<int>(from, word.studyDayNumber)] ??= []).add(word);
  }

  List<CapturedWord> take(int day) {
    for (final word in _arriving.remove(day) ?? const <CapturedWord>[]) {
      _queueFor(word).add(word);
    }
    _carried.sort((a, b) => a.due.compareTo(b.due));
    _reviews.sort(_byNeed);
    final places = StudyPlan.dayLimit - _doneToday(day, path.isOwn);
    final relearned = _doneToday(
      day,
      (word) => !path.isOwn(word) && word.relearnedOn(today),
    );
    final reviews = _first(_reviews, places);
    return [
      ..._first(_carried, LearningPath.carriedLimit - relearned),
      ...reviews,
      ..._first(_fresh, places - reviews.length),
    ];
  }

  List<CapturedWord> _queueFor(CapturedWord word) {
    if (!path.isOwn(word)) return _carried;
    return word.reps > 0 ? _reviews : _fresh;
  }

  int _doneToday(int day, bool Function(CapturedWord) counts) => day != today
      ? 0
      : path.words
            .where(
              (word) =>
                  word.lastReview != null &&
                  dayNumber(word.lastReview!) == today &&
                  counts(word),
            )
            .length;

  static List<CapturedWord> _first(List<CapturedWord> queue, int places) {
    final count = places.clamp(0, queue.length);
    final taken = queue.sublist(0, count);
    queue.removeRange(0, count);
    return taken;
  }

  static int _byNeed(CapturedWord a, CapturedWord b) {
    if (a.toRelearn != b.toRelearn) return a.toRelearn ? -1 : 1;
    return a.due.compareTo(b.due);
  }
}
