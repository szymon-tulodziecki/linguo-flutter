import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/study_activity.dart';
import '../../theme/app_theme.dart';
import '../../theme/eink_theme.dart';
import '../../theme/surface_layout.dart';
import '../../utils/plural.dart';
import 'month_swipe.dart';

part 'activity_calendar_paper.dart';
part 'activity_calendar_parts.dart';

class ActivityCalendar extends StatelessWidget {
  const ActivityCalendar({
    super.key,
    required this.days,
    required this.today,
    this.selected,
    this.onSelect,
    this.onPrevious,
    this.onNext,
    this.details,
  });

  final List<ActivityDay> days;
  final DateTime today;
  final DateTime? selected;
  final ValueChanged<DateTime>? onSelect;
  final VoidCallback? onPrevious;
  final VoidCallback? onNext;
  final Widget? details;

  static const _weekdays = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];

  String get _summary {
    final practised = days.where((day) => day.learned).length;
    final read = days.where((day) => day.read).length;
    return '${counted(practised, 'practice day')} · '
        '${counted(read, 'reading day')}';
  }

  Widget _heading(BuildContext context) => Row(
    children: [
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              MaterialLocalizations.of(context)
                  .formatMonthYear(days.first.date),
              style: TextStyle(
                fontFamily: bookFont,
                fontSize: tabletTextSize(context, 23),
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              _summary,
              style: TextStyle(
                color: paperInk(context, slate),
                fontSize: tabletTextSize(context, 12),
              ),
            ),
          ],
        ),
      ),
      IconButton(
        tooltip: 'Previous month',
        onPressed: onPrevious,
        icon: const Icon(Icons.chevron_left),
      ),
      IconButton(
        tooltip: 'Next month',
        onPressed: onNext,
        icon: const Icon(Icons.chevron_right),
      ),
    ],
  );

  List<List<ActivityDay?>> get _weeks {
    final cells = [
      for (var blank = 1; blank < days.first.date.weekday; blank++) null,
      ...days,
    ];
    return [
      for (var start = 0; start < cells.length; start += 7)
        [
          for (var index = start; index < start + 7; index++)
            index < cells.length ? cells[index] : null,
        ],
    ];
  }

  @override
  Widget build(BuildContext context) {
    final eink = isEink(context);
    return Material(
      color: eink ? Colors.white : glassFill,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
        side: BorderSide(color: eink ? Colors.black : rule),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _heading(context),
            const SizedBox(height: 12),
            MonthSwipe(
              month: days.first.date,
              onPrevious: onPrevious,
              onNext: onNext,
              child: Column(
                children: [
                  const _WeekdayLabels(),
                  for (final week in _weeks) ...[
                    const SizedBox(height: 6),
                    _WeekTrack(
                      days: week,
                      today: today,
                      selected: selected,
                      onSelect: onSelect,
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 12),
            const _ActivityKey(),
            if (details case final details?) ...[
              const SizedBox(height: 12),
              const Divider(height: 1),
              const SizedBox(height: 12),
              details,
            ],
          ],
        ),
      ),
    );
  }
}
