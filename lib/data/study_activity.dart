import 'dart:math';

import '../utils/day.dart';
import 'captured_word.dart';
import 'library_book.dart';
import 'study_plan.dart';

class ActivityDay {
  const ActivityDay({
    required this.date,
    this.read = false,
    this.practised = 0,
    this.planned,
  });

  final DateTime date;
  final bool read;
  final int practised;
  final PlannedDay? planned;

  bool get learned => practised > 0;
}

class ActivityHistory {
  const ActivityHistory({
    this.practised = const {},
    this.read = const {},
    this.since,
  });

  factory ActivityHistory.fromRow(Map<String, dynamic> row) => ActivityHistory(
    practised: {
      for (final MapEntry(:key, :value) in (row['practised'] as Map).entries)
        DateTime.parse(key as String): value as int,
    },
    read: {
      for (final day in row['read'] as List) DateTime.parse(day as String),
    },
    since: _earliest([
      for (final key in ['firstRead', 'firstPractised'])
        if (row[key] case final String time) dayOf(DateTime.parse(time)),
    ]),
  );

  final Map<DateTime, int> practised;
  final Set<DateTime> read;
  final DateTime? since;

  static DateTime? _earliest(Iterable<DateTime> days) =>
      days.isEmpty ? null : days.reduce((a, b) => a.isBefore(b) ? a : b);

  factory ActivityHistory.latest({
    required List<LibraryBook> books,
    required List<CapturedWord> words,
    Map<DateTime, Set<String>> freely = const {},
  }) {
    final latest = {
      for (final MapEntry(:key, :value) in freely.entries) key: {...value},
    };
    for (final word in words) {
      final reviewed = word.lastReview;
      if (reviewed == null) continue;
      (latest[dayOf(reviewed)] ??= {}).add(word.identity);
    }
    return ActivityHistory(
      practised: latest.map((day, words) => MapEntry(day, words.length)),
      read: {
        for (final book in books)
          if (book.lastOpenedAt case final opened?) dayOf(opened),
      },
      since: _earliest([
        for (final book in books)
          if (book.lastOpenedAt case final opened?) dayOf(opened),
        for (final word in words) ...[
          dayOf(word.addedAt),
          if (word.lastReview case final reviewed?) dayOf(reviewed),
        ],
      ]),
    );
  }

  ActivityHistory and(ActivityHistory other) => ActivityHistory(
    practised: {
      ...practised,
      for (final MapEntry(key: day, value: count) in other.practised.entries)
        day: max(count, practised[day] ?? 0),
    },
    read: {...read, ...other.read},
    since: _earliest([?since, ?other.since]),
  );

  List<ActivityDay> month(DateTime month, StudyPlan? plan) => [
    for (final day in daysOfMonth(month))
      ActivityDay(
        date: day,
        read: read.contains(day),
        practised: practised[day] ?? 0,
        planned: plan?.days[day],
      ),
  ];
}
