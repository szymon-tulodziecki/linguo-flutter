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

  PlannedDay unanswered(DateTime now) => PlannedDay(date, [
    for (final word in words)
      if (!word.answeredOn(now)) word,
  ]);
}

class StudyPlan {
  const StudyPlan._(this.days);

  factory StudyPlan.forecast(
    LearningPath path, {
    required DateTime now,
    required DateTime until,
    required ExpectedReview review,
  }) {
    final queue = _SessionQueue(path, dayNumber(now));
    final days = <DateTime, PlannedDay>{};
    for (var number = queue.next; number <= dayNumber(until); number++) {
      final planned = queue.take(number);
      if (planned.isEmpty) continue;
      final day = dayNumbered(number);
      days[day] = PlannedDay(day, planned);
      final noon = DateTime(day.year, day.month, day.day, 12);
      queue.started.addAll(planned.map((word) => review(word, noon)));
      number += path.rhythm.every - 1;
    }
    return StudyPlan._(days);
  }

  static const sessionLimit = 50;

  final Map<DateTime, PlannedDay> days;

  DateTime? firstAfter(DateTime day) =>
      days.keys.where((planned) => planned.isAfter(day)).firstOrNull;

  static PlannedDay? next(LearningPath path, {required DateTime now}) {
    if (path.isEmpty) return null;
    final queue = _SessionQueue(path, dayNumber(now));
    final number = path.fresh.isNotEmpty
        ? queue.next
        : max(
            queue.next,
            path.started.map((word) => word.studyDayNumber).reduce(min),
          );
    return PlannedDay(dayNumbered(number), queue.take(number));
  }

  static List<CapturedWord> wordsFor(
    DateTime day,
    LearningPath path, {
    required DateTime now,
  }) {
    final queue = _SessionQueue(path, dayNumber(now));
    final number = dayNumber(day);
    return number < queue.next ? const [] : queue.take(number);
  }
}

class _SessionQueue {
  _SessionQueue(this.path, this.today)
    : started = [...path.started],
      _fresh = [...path.fresh];

  final LearningPath path;
  final int today;
  final List<CapturedWord> started;
  final List<CapturedWord> _fresh;

  late final List<CapturedWord> _doneToday = [
    for (final word in path.started)
      if (word.lastReview case final reviewed?)
        if (dayNumber(reviewed) == today) word,
  ];

  late final int next = _next();

  int _next() {
    final days = [
      for (final word in path.started)
        if (word.lastReview case final reviewed?) dayNumber(reviewed),
    ];
    if (days.isEmpty) return today;
    final last = days.reduce(max);
    if (last >= today && _session(today).isNotEmpty) return today;
    return max(today, last + path.rhythm.every);
  }

  List<CapturedWord> take(int day) {
    final session = _session(day);
    final taken = {for (final word in session) word.identity};
    started.removeWhere((word) => taken.contains(word.identity));
    _fresh.removeWhere((word) => taken.contains(word.identity));
    return session;
  }

  List<CapturedWord> _session(int day) {
    final done = day == today ? _doneToday : const <CapturedWord>[];
    final places = max(0, StudyPlan.sessionLimit - done.length);
    final due = started.where((word) => word.studyDayNumber <= day).toList()
      ..sort((a, b) => a.due.compareTo(b.due));
    final reviews = due.take(places).toList();
    final begun = done.where((word) => word.reps == 1).length;
    final room = min(path.rhythm.newWords - begun, places - reviews.length);
    return [...reviews, ..._fresh.take(max(0, room))];
  }
}
