import 'dart:math' as math;

import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/study_activity.dart';
import '../../theme/app_theme.dart';
import '../../theme/card_surface.dart';
import '../../theme/compact_theme.dart';
import '../../theme/eink_theme.dart';
import '../../theme/surface_layout.dart';
import '../../utils/plural.dart';
import 'month_swipe.dart';

part 'activity_calendar_parts.dart';

class ActivityCalendar extends StatelessWidget {
  const ActivityCalendar({
    super.key,
    required this.days,
    required this.today,
    this.onPrevious,
    this.onNext,
    this.notice,
    this.fillHeight = false,
  });

  final List<ActivityDay> days;
  final DateTime today;
  final VoidCallback? onPrevious;
  final VoidCallback? onNext;
  final Widget? notice;
  final bool fillHeight;

  static const _weekdays = ['Mo', 'Tu', 'We', 'Th', 'Fr', 'Sa', 'Su'];

  Widget _heading(BuildContext context) => Row(
    children: [
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              MaterialLocalizations.of(context)
                  .formatMonthYear(days.first.date),
              style: headingStyle(context)
                  .copyWith(fontSize: isCompactEink(context) ? 18 : null),
            ),
            if (isCompactEink(context)) _ActivityKey(days: days),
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

  double _dayHeight(BuildContext context) {
    final scale = math.max(1, MediaQuery.textScalerOf(context).scale(14) / 14);
    if (isCompactEink(context)) return 28.0 * scale;
    return (isTabletSurface(context) ? 54.0 : 44.0) * scale;
  }

  Widget _month(BuildContext context) {
    final height = _dayHeight(context);
    return Column(
      children: [
        const _WeekdayLabels(),
        for (final (index, week) in _weeks.indexed) ...[
          if (index > 0)
            Divider(
              height: isCompactEink(context) ? 3 : 7,
              thickness: 1,
              color: paperInk(context, rule),
            ),
          _sized(
            Padding(
              padding: EdgeInsets.only(top: index > 0 ? 0 : 2),
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: height),
                child: fillHeight
                    ? _Week(days: week, today: today)
                    : SizedBox(
                        height: height,
                        child: _Week(days: week, today: today),
                      ),
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _sized(Widget child) => fillHeight ? Expanded(child: child) : child;

  @override
  Widget build(BuildContext context) {
    final dense = isCompactEink(context);
    return CardSurface(
      child: Padding(
        padding: dense
            ? const EdgeInsets.fromLTRB(8, 2, 8, 6)
            : const EdgeInsets.fromLTRB(16, 10, 16, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: EdgeInsets.only(left: dense ? 6 : 0),
              child: _heading(context),
            ),
            _sized(
              MonthSwipe(
                month: days.first.date,
                onPrevious: onPrevious,
                onNext: onNext,
                child: _month(context),
              ),
            ),
            if (!dense) ...[
              const SizedBox(height: 14),
              _ActivityKey(days: days),
            ],
            if (notice case final notice?) ...[
              SizedBox(height: dense ? 4 : 12),
              const Divider(height: 1),
              SizedBox(height: dense ? 4 : 12),
              notice,
            ],
          ],
        ),
      ),
    );
  }
}
