import 'dart:math' as math;

import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/study_activity.dart';
import '../../theme/app_theme.dart';
import '../../theme/compact_theme.dart';
import '../../theme/eink_theme.dart';
import '../../theme/surface_layout.dart';
import '../../utils/plural.dart';
import 'month_swipe.dart';
import '../../theme/paper_surface.dart';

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

  int get _practiceDays => days.where((day) => day.learned).length;

  int get _readingDays => days.where((day) => day.read).length;

  String get _summary =>
      '${counted(_practiceDays, 'practice day')} · '
      '${counted(_readingDays, 'reading day')}';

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
                fontSize: tabletTextSize(
                  context,
                  isCompactEink(context) ? 18 : 23,
                ),
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 2),
            if (isCompactEink(context))
              _ActivityKey(read: _readingDays, practised: _practiceDays)
            else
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
    final dense = isCompactEink(context);
    return PaperMaterial(
      color: eink ? Colors.white : glassFill,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
        side: BorderSide(color: eink ? Colors.black : rule),
      ),
      child: Padding(
        padding: EdgeInsets.all(dense ? 8 : 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _heading(context),
            SizedBox(height: dense ? 0 : 12),
            MonthSwipe(
              month: days.first.date,
              onPrevious: onPrevious,
              onNext: onNext,
              child: Column(
                children: [
                  const _WeekdayLabels(),
                  if (dense)
                    for (final week in _weeks) ...[
                      const SizedBox(height: 2),
                      _WeekTrack(
                        days: week,
                        today: today,
                        selected: selected,
                        onSelect: onSelect,
                      ),
                    ]
                  else ...[
                    const SizedBox(height: 6),
                    _MonthGrid(
                      weeks: _weeks,
                      today: today,
                      selected: selected,
                      onSelect: onSelect,
                    ),
                  ],
                ],
              ),
            ),
            if (!dense) ...[const SizedBox(height: 12), const _ActivityKey()],
            if (details case final details?) ...[
              SizedBox(height: dense ? 4 : 12),
              const Divider(height: 1),
              SizedBox(height: dense ? 4 : 12),
              details,
            ],
          ],
        ),
      ),
    );
  }
}
