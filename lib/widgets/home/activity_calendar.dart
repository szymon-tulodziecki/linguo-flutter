import 'package:flutter/material.dart';

import '../../data/captured_word.dart';
import '../../data/library_book.dart';
import '../../theme/app_artwork.dart';
import '../../theme/app_theme.dart';
import '../../theme/eink_theme.dart';

class ActivityDay {
  const ActivityDay({
    required this.date,
    required this.read,
    required this.learned,
  });

  final DateTime date;
  final bool read;
  final bool learned;
  bool get active => read || learned;
}

List<ActivityDay> recentActivity({
  required List<LibraryBook> books,
  required List<CapturedWord> words,
  DateTime? now,
}) {
  final today = _dateOnly((now ?? DateTime.now()).toLocal());
  return [
    for (var offset = 6; offset >= 0; offset--)
      _activityFor(
        today.subtract(Duration(days: offset)),
        books: books,
        words: words,
      ),
  ];
}

ActivityDay _activityFor(
  DateTime day, {
  required List<LibraryBook> books,
  required List<CapturedWord> words,
}) => ActivityDay(
  date: day,
  read: books.any((book) {
    final opened = book.lastOpenedAt;
    return opened != null && _dateOnly(opened.toLocal()) == day;
  }),
  learned: words.any((word) {
    final reviewed = word.lastReview;
    return reviewed != null && _dateOnly(reviewed.toLocal()) == day;
  }),
);

DateTime _dateOnly(DateTime date) => DateTime(date.year, date.month, date.day);

class ActivityCalendar extends StatelessWidget {
  const ActivityCalendar({super.key, required this.days, this.compact = false});

  final List<ActivityDay> days;
  final bool compact;

  static const _weekdays = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];

  @override
  Widget build(BuildContext context) {
    final eink = isEink(context);
    final activeDays = days.where((day) => day.active).length;
    return Material(
      color: eink ? Colors.white : const Color(0xFFF1EDE4),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(eink ? 0 : 20),
        side: BorderSide(
          color: eink ? Colors.black : rule,
          width: eink ? 1.5 : 1,
        ),
      ),
      child: Padding(
        padding: EdgeInsets.all(compact ? 14 : 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Your rhythm',
                        style: TextStyle(
                          fontFamily: bookFont,
                          fontSize: compact ? 18 : 22,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        activeDays == 0
                            ? 'Your next session starts the week.'
                            : '$activeDays active ${activeDays == 1 ? 'day' : 'days'} this week',
                        style: TextStyle(
                          color: paperInk(context, slate),
                          fontSize: compact ? 11 : 12,
                        ),
                      ),
                    ],
                  ),
                ),
                if (!compact) ...[
                  _Legend(
                    asset: 'assets/illustrations/activity-reading.png',
                    label: 'Read',
                  ),
                  const SizedBox(width: 12),
                  _Legend(
                    asset: 'assets/illustrations/activity-learning.png',
                    label: 'Learn',
                  ),
                ],
              ],
            ),
            SizedBox(height: compact ? 12 : 18),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final day in days)
                  Expanded(
                    child: _DayCell(day: day, compact: compact),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _DayCell extends StatelessWidget {
  const _DayCell({required this.day, required this.compact});

  final ActivityDay day;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final eink = isEink(context);
    final weekday = ActivityCalendar._weekdays[day.date.weekday - 1];
    return Semantics(
      label:
          '${day.date.day}, ${day.read ? 'reading complete' : 'no reading'}, ${day.learned ? 'learning complete' : 'no learning'}',
      child: Column(
        children: [
          Text(
            weekday,
            style: TextStyle(
              fontFamily: 'IBMPlexMono',
              fontSize: compact ? 9 : 10,
              color: paperInk(context, slate),
            ),
          ),
          const SizedBox(height: 6),
          Container(
            height: compact ? 42 : 54,
            margin: const EdgeInsets.symmetric(horizontal: 2),
            decoration: BoxDecoration(
              color: eink
                  ? Colors.white
                  : day.active
                  ? Colors.white.withValues(alpha: .8)
                  : Colors.transparent,
              borderRadius: BorderRadius.circular(eink ? 0 : 12),
              border: Border.all(
                color: eink
                    ? Colors.black
                    : day.active
                    ? teal.withValues(alpha: .25)
                    : rule,
              ),
            ),
            child: day.active
                ? Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      if (day.read)
                        _ActivityIcon(
                          asset: 'assets/illustrations/activity-reading.png',
                          size: day.learned ? 20 : 25,
                        ),
                      if (day.read && day.learned) const SizedBox(width: 1),
                      if (day.learned)
                        _ActivityIcon(
                          asset: 'assets/illustrations/activity-learning.png',
                          size: day.read ? 20 : 25,
                        ),
                    ],
                  )
                : Center(
                    child: Container(
                      width: 4,
                      height: 4,
                      decoration: BoxDecoration(
                        color: eink
                            ? Colors.black
                            : slate.withValues(alpha: .35),
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
          ),
          const SizedBox(height: 5),
          Text(
            '${day.date.day}',
            style: TextStyle(
              fontSize: compact ? 10 : 11,
              fontWeight: day.active ? FontWeight.w700 : FontWeight.w400,
              color: paperInk(context, day.active ? ink : slate),
            ),
          ),
        ],
      ),
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend({required this.asset, required this.label});

  final String asset;
  final String label;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      _ActivityIcon(asset: asset, size: 20),
      const SizedBox(width: 4),
      Text(label, style: const TextStyle(fontSize: 11, color: slate)),
    ],
  );
}

class _ActivityIcon extends StatelessWidget {
  const _ActivityIcon({required this.asset, required this.size});

  final String asset;
  final double size;

  @override
  Widget build(BuildContext context) => Image.asset(
    appArtwork(context, asset),
    width: size,
    height: size,
    fit: BoxFit.contain,
    excludeFromSemantics: true,
  );
}
