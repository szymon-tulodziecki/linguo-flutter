import 'package:flutter/material.dart';

import '../../data/captured_word.dart';
import '../../data/library_book.dart';
import '../../theme/app_theme.dart';
import '../../theme/eink_theme.dart';
import '../../theme/surface_layout.dart';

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
    for (var offset = 13; offset >= 0; offset--)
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
  static const _months = [
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];

  @override
  Widget build(BuildContext context) {
    final eink = isEink(context);
    final visibleDays = days.length > 14
        ? days.sublist(days.length - 14)
        : days;
    final activeDays = visibleDays.where((day) => day.active).length;
    final reference = visibleDays.isEmpty
        ? DateTime.now()
        : visibleDays.last.date;
    final firstWeek = visibleDays.take(7).toList();
    final secondWeek = visibleDays.skip(7).take(7).toList();

    return Material(
      color: eink ? Colors.white : glassFill,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(eink ? 0 : 22),
        side: BorderSide(
          color: eink ? Colors.black : rule,
          width: eink ? 1.5 : 1,
        ),
      ),
      child: Padding(
        padding: EdgeInsets.all(compact ? 12 : 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${_months[reference.month - 1]} ${reference.year}',
                        style: TextStyle(
                          fontFamily: bookFont,
                          fontSize: compact ? 18 : tabletTextSize(context, 23),
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        activeDays == 0
                            ? 'Begin your first streak'
                            : '$activeDays active ${activeDays == 1 ? 'day' : 'days'} · keep the line going',
                        style: TextStyle(
                          color: paperInk(context, slate),
                          fontSize: compact ? 10 : tabletTextSize(context, 12),
                        ),
                      ),
                    ],
                  ),
                ),
                if (!compact) const _ActivityKey(),
              ],
            ),
            SizedBox(height: compact ? 10 : 16),
            if (firstWeek.isNotEmpty) ...[
              _WeekdayLabels(days: firstWeek, compact: compact),
              SizedBox(height: compact ? 4 : 6),
              _WeekTrack(days: firstWeek, compact: compact, today: reference),
            ],
            if (secondWeek.isNotEmpty) ...[
              SizedBox(height: compact ? 6 : 9),
              _WeekTrack(days: secondWeek, compact: compact, today: reference),
            ],
          ],
        ),
      ),
    );
  }
}

class _WeekdayLabels extends StatelessWidget {
  const _WeekdayLabels({required this.days, required this.compact});

  final List<ActivityDay> days;
  final bool compact;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      for (final day in days)
        Expanded(
          child: Text(
            ActivityCalendar._weekdays[day.date.weekday - 1],
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: 'IBMPlexMono',
              fontSize: compact ? 8 : tabletTextSize(context, 10),
              fontWeight: FontWeight.w700,
              color: paperInk(context, slate),
            ),
          ),
        ),
    ],
  );
}

class _WeekTrack extends StatelessWidget {
  const _WeekTrack({
    required this.days,
    required this.compact,
    required this.today,
  });

  final List<ActivityDay> days;
  final bool compact;
  final DateTime today;

  @override
  Widget build(BuildContext context) {
    final eink = isEink(context);
    return Container(
      height: compact ? 39 : 50,
      padding: EdgeInsets.all(compact ? 2 : 3),
      decoration: BoxDecoration(
        color: eink ? Colors.white : const Color(0xFFF4EEDF),
        borderRadius: BorderRadius.circular(eink ? 0 : 28),
        border: Border.all(color: eink ? Colors.black : rule),
      ),
      child: Row(
        children: [
          for (var index = 0; index < days.length; index++)
            Expanded(
              child: _TrackDay(
                day: days[index],
                compact: compact,
                isToday: days[index].date == today,
                joinsLeft: index > 0 && days[index - 1].active,
                joinsRight: index < days.length - 1 && days[index + 1].active,
              ),
            ),
        ],
      ),
    );
  }
}

class _TrackDay extends StatelessWidget {
  const _TrackDay({
    required this.day,
    required this.compact,
    required this.isToday,
    required this.joinsLeft,
    required this.joinsRight,
  });

  final ActivityDay day;
  final bool compact;
  final bool isToday;
  final bool joinsLeft;
  final bool joinsRight;

  @override
  Widget build(BuildContext context) {
    final eink = isEink(context);
    final activeColor = eink
        ? Colors.black
        : day.read && day.learned
        ? ink
        : day.learned
        ? coral
        : teal;
    final radius = Radius.circular(eink ? 0 : 24);

    return Semantics(
      label:
          '${day.date.day}${isToday ? ', today' : ''}, ${day.read ? 'reading complete' : 'no reading'}, ${day.learned ? 'practice complete' : 'no practice'}',
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        height: double.infinity,
        decoration: day.active
            ? BoxDecoration(
                color: activeColor,
                borderRadius: BorderRadius.horizontal(
                  left: joinsLeft ? Radius.zero : radius,
                  right: joinsRight ? Radius.zero : radius,
                ),
              )
            : null,
        child: Stack(
          alignment: Alignment.center,
          children: [
            if (isToday) _TodayRing(active: day.active, compact: compact),
            Text(
              '${day.date.day}',
              style: TextStyle(
                fontSize: compact ? 11 : tabletTextSize(context, 14),
                fontWeight: FontWeight.w800,
                color: day.active
                    ? Colors.white
                    : paperInk(context, const Color(0xFF986C2F)),
              ),
            ),
            if (day.active)
              Positioned(
                bottom: compact ? 2 : 4,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _SignalDot(on: day.read),
                    const SizedBox(width: 3),
                    _SignalDot(on: day.learned),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _TodayRing extends StatelessWidget {
  const _TodayRing({required this.active, required this.compact});

  final bool active;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final eink = isEink(context);
    final color = active
        ? Colors.white
        : eink
        ? Colors.black
        : coral;
    return Container(
      width: compact ? 27 : 36,
      height: compact ? 27 : 36,
      padding: EdgeInsets.all(eink && !active ? 3 : 0),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: color, width: active ? 1.5 : 2),
      ),
      child: eink && !active
          ? DecoratedBox(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: Colors.black),
              ),
            )
          : null,
    );
  }
}

class _SignalDot extends StatelessWidget {
  const _SignalDot({required this.on});

  final bool on;

  @override
  Widget build(BuildContext context) => Container(
    width: 3,
    height: 3,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      color: on ? Colors.white : Colors.white38,
    ),
  );
}

class _ActivityKey extends StatelessWidget {
  const _ActivityKey();

  @override
  Widget build(BuildContext context) => const Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      _KeySwatch(color: teal, label: 'READ'),
      SizedBox(width: 10),
      _KeySwatch(color: coral, label: 'PRACTICE'),
    ],
  );
}

class _KeySwatch extends StatelessWidget {
  const _KeySwatch({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
        width: 14,
        height: 5,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(4),
        ),
      ),
      const SizedBox(width: 4),
      Text(
        label,
        style: const TextStyle(
          fontFamily: 'IBMPlexMono',
          fontSize: 8,
          fontWeight: FontWeight.w700,
          letterSpacing: .6,
          color: slate,
        ),
      ),
    ],
  );
}
