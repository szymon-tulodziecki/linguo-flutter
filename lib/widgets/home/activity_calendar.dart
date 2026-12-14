import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/captured_word.dart';
import '../../data/library_book.dart';
import '../../theme/app_theme.dart';
import '../../theme/eink_theme.dart';
import '../../theme/surface_layout.dart';
import '../../utils/plural.dart';

part 'activity_calendar_paper.dart';
part 'activity_calendar_parts.dart';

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

  Widget _summary(BuildContext context, DateTime reference, int activeDays) {
    final streak = activeDays == 0
        ? 'Begin your first streak'
        : '${counted(activeDays, 'active day')} · keep the line going';
    return Row(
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
                streak,
                style: TextStyle(
                  color: paperInk(context, slate),
                  fontSize: compact ? 10 : tabletTextSize(context, 12),
                ),
              ),
            ],
          ),
        ),
        if (!compact && isEink(context)) const _ActivityKey(),
      ],
    );
  }

  List<Widget> _weeks(List<ActivityDay> visible, DateTime reference) {
    final firstWeek = visible.take(7).toList();
    final secondWeek = visible.skip(7).take(7).toList();
    return [
      if (firstWeek.isNotEmpty) ...[
        _WeekdayLabels(days: firstWeek, compact: compact),
        SizedBox(height: compact ? 4 : 6),
        _WeekTrack(days: firstWeek, compact: compact, today: reference),
      ],
      if (secondWeek.isNotEmpty) ...[
        SizedBox(height: compact ? 6 : 9),
        _WeekTrack(days: secondWeek, compact: compact, today: reference),
      ],
    ];
  }

  @override
  Widget build(BuildContext context) {
    final eink = isEink(context);
    final visible = days.length > 14 ? days.sublist(days.length - 14) : days;
    final activeDays = visible.where((day) => day.active).length;
    final reference = visible.isEmpty ? DateTime.now() : visible.last.date;
    return Material(
      color: eink ? Colors.white : glassFill,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
        side: BorderSide(color: eink ? Colors.black : rule),
      ),
      child: Padding(
        padding: EdgeInsets.all(compact ? 12 : 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _summary(context, reference, activeDays),
            SizedBox(height: compact ? 10 : 16),
            ..._weeks(visible, reference),
          ],
        ),
      ),
    );
  }
}
