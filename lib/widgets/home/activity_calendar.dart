import 'package:flutter/material.dart';

import '../../data/captured_word.dart';
import '../../data/library_book.dart';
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

  @override
  Widget build(BuildContext context) {
    final eink = isEink(context);
    final activeDays = days.where((day) => day.active).length;
    return Material(
      color: eink ? Colors.white : glassFill,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(eink ? 0 : 18),
        side: BorderSide(
          color: eink ? Colors.black : rule,
          width: eink ? 1.5 : 1,
        ),
      ),
      child: Padding(
        padding: EdgeInsets.all(compact ? 12 : 18),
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
                        'Activity',
                        style: TextStyle(
                          fontFamily: bookFont,
                          fontSize: compact ? 18 : 22,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        activeDays == 0
                            ? 'No sessions in the last 14 days'
                            : '$activeDays active ${activeDays == 1 ? 'day' : 'days'} in the last 14 days',
                        style: TextStyle(
                          color: paperInk(context, slate),
                          fontSize: compact ? 10 : 12,
                        ),
                      ),
                    ],
                  ),
                ),
                _Legend(
                  icon: Icons.menu_book_rounded,
                  label: 'Read',
                  color: teal,
                ),
                SizedBox(width: compact ? 7 : 12),
                _Legend(
                  icon: Icons.school_rounded,
                  label: 'Learn',
                  color: const Color(0xFFB45F45),
                ),
              ],
            ),
            SizedBox(height: compact ? 10 : 14),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 7,
                mainAxisSpacing: compact ? 5 : 7,
                crossAxisSpacing: compact ? 4 : 7,
                childAspectRatio: compact ? .95 : 1.12,
              ),
              itemCount: days.length,
              itemBuilder: (context, index) => _DayCell(
                day: days[index],
                weekday: _weekdays[days[index].date.weekday - 1],
                compact: compact,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DayCell extends StatelessWidget {
  const _DayCell({
    required this.day,
    required this.weekday,
    required this.compact,
  });

  final ActivityDay day;
  final String weekday;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final eink = isEink(context);
    final background = day.read && day.learned
        ? const Color(0xFFF1E8D2)
        : day.read
        ? const Color(0xFFE7EEE8)
        : day.learned
        ? const Color(0xFFF4E5DF)
        : Colors.transparent;
    return Semantics(
      label:
          '${day.date.day}, ${day.read ? 'reading complete' : 'no reading'}, ${day.learned ? 'learning complete' : 'no learning'}',
      child: Container(
        padding: EdgeInsets.all(compact ? 5 : 7),
        decoration: BoxDecoration(
          color: eink ? Colors.white : background,
          borderRadius: BorderRadius.circular(eink ? 0 : 10),
          border: Border.all(
            color: eink
                ? Colors.black
                : day.active
                ? ink.withValues(alpha: .16)
                : rule,
            width: eink && day.active ? 2 : 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  weekday,
                  style: TextStyle(
                    fontFamily: 'IBMPlexMono',
                    fontSize: compact ? 8 : 9,
                    color: paperInk(context, slate),
                  ),
                ),
                const Spacer(),
                Text(
                  '${day.date.day}',
                  style: TextStyle(
                    fontSize: compact ? 9 : 10,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            const Spacer(),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                if (!day.active)
                  Container(
                    width: 10,
                    height: 1,
                    color: eink ? Colors.black : slate.withValues(alpha: .35),
                  ),
                if (day.read)
                  _ActivityMark(
                    icon: Icons.menu_book_rounded,
                    color: teal,
                    compact: compact,
                  ),
                if (day.read && day.learned) const SizedBox(width: 2),
                if (day.learned)
                  _ActivityMark(
                    icon: Icons.school_rounded,
                    color: const Color(0xFFB45F45),
                    compact: compact,
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ActivityMark extends StatelessWidget {
  const _ActivityMark({
    required this.icon,
    required this.color,
    required this.compact,
  });

  final IconData icon;
  final Color color;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final foreground = isEink(context) ? Colors.black : color;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Icon(icon, size: compact ? 14 : 17, color: foreground),
        Positioned(
          right: -2,
          bottom: -2,
          child: Container(
            decoration: BoxDecoration(
              color: isEink(context) ? Colors.white : cream,
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.check_circle,
              size: compact ? 8 : 10,
              color: foreground,
            ),
          ),
        ),
      ],
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend({required this.icon, required this.label, required this.color});

  final IconData icon;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(icon, size: 15, color: isEink(context) ? Colors.black : color),
      const SizedBox(width: 3),
      Text(
        label,
        style: TextStyle(fontSize: 10, color: paperInk(context, slate)),
      ),
    ],
  );
}
