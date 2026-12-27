part of 'activity_calendar.dart';

const readActivityIcon = 'reading.svg';
const practiceActivityIcon = 'vocabulary.svg';
const bothActivitiesIcon = 'reading_vocabulary.svg';
const plannedActivityIcon = 'planned.svg';

Widget activityIcon(
  BuildContext context,
  String icon,
  double size, {
  bool inverted = false,
}) => SvgPicture.asset(
  'assets/icons/activity/${isEink(context) ? 'eink' : 'color'}/$icon',
  width: size,
  height: size,
  colorFilter: inverted
      ? const ColorFilter.matrix([
          ...[-1, 0, 0, 0, 255],
          ...[0, -1, 0, 0, 255],
          ...[0, 0, -1, 0, 255],
          ...[0, 0, 0, 1, 0],
        ])
      : null,
);

class _WeekdayLabels extends StatelessWidget {
  const _WeekdayLabels();

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Row(
      children: [
        for (final weekday in ActivityCalendar._weekdays)
          Expanded(
            child: Text(
              weekday,
              textAlign: TextAlign.center,
              style: labelStyle(context)
                  .copyWith(color: paperInk(context, slate)),
            ),
          ),
      ],
    ),
  );
}

class _Week extends StatelessWidget {
  const _Week({required this.days, required this.today});

  final List<ActivityDay?> days;
  final DateTime today;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: 4,
    children: [
      for (final day in days)
        Expanded(
          child: day == null
              ? const SizedBox.shrink()
              : Semantics(
                  container: true,
                  label: _dayLabel(day, isToday: day.date == today),
                  excludeSemantics: true,
                  child: _Day(day: day, isToday: day.date == today),
                ),
        ),
    ],
  );
}

class _Day extends StatelessWidget {
  const _Day({required this.day, required this.isToday});

  final ActivityDay day;
  final bool isToday;

  List<String> get _icons => [
    if (day.read && day.learned)
      bothActivitiesIcon
    else if (day.read)
      readActivityIcon
    else if (day.learned)
      practiceActivityIcon,
    if (day.planned != null) plannedActivityIcon,
  ];

  BoxDecoration? _decoration(bool eink, {required bool active}) {
    if (!isToday && !active) return null;
    final radius = BorderRadius.circular(cellRadius);
    if (eink) {
      return BoxDecoration(
        color: isToday ? Colors.black : Colors.white,
        border: Border.all(),
        borderRadius: radius,
      );
    }
    return BoxDecoration(
      color: isToday ? todayFill : activeDayFill,
      border: isToday ? Border.all(width: 2, color: coral) : null,
      borderRadius: radius,
    );
  }

  @override
  Widget build(BuildContext context) {
    final eink = isEink(context);
    final dense = isCompactEink(context);
    final icons = _icons;
    final inverted = eink && isToday;
    return Container(
      alignment: Alignment.center,
      padding: EdgeInsets.all(dense ? 1 : 3),
      decoration: _decoration(eink, active: icons.isNotEmpty),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Flex(
          direction: dense ? Axis.horizontal : Axis.vertical,
          mainAxisSize: MainAxisSize.min,
          spacing: 2,
          children: [
            Text(
              '${day.date.day}',
              style: TextStyle(
                fontSize: dense ? 15 : 14,
                height: 1.2,
                fontWeight: icons.isEmpty && !isToday
                    ? FontWeight.w600
                    : FontWeight.w800,
                color: inverted
                    ? Colors.white
                    : paperInk(context, icons.isEmpty ? slate : ink),
              ),
            ),
            if (icons.isNotEmpty)
              Row(
                mainAxisSize: MainAxisSize.min,
                spacing: 2,
                children: [
                  for (final icon in icons)
                    activityIcon(context, icon, 16, inverted: inverted),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

String _dayLabel(ActivityDay day, {required bool isToday}) {
  final planned = day.planned;
  return [
    '${day.date.day}',
    if (isToday) 'today',
    day.read ? 'reading complete' : 'no reading',
    day.learned ? 'practice complete' : 'no practice',
    if (planned != null) '${counted(planned.words.length, 'word')} planned',
  ].join(', ');
}

class _ActivityKey extends StatelessWidget {
  const _ActivityKey({required this.days});

  final List<ActivityDay> days;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 14,
    runSpacing: 6,
    children: [
      for (final (icon, count, label) in [
        (readActivityIcon, days.where((day) => day.read).length, 'reading'),
        (
          practiceActivityIcon,
          days.where((day) => day.learned).length,
          'practice',
        ),
        (
          plannedActivityIcon,
          days.where((day) => day.planned != null).length,
          'planned',
        ),
      ])
        Semantics(
          label: '$label, ${counted(count, 'day')}',
          excludeSemantics: true,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              spacing: 5,
              children: [
                activityIcon(context, icon, 18),
                Text(
                  '$count $label',
                  style: labelStyle(context).copyWith(
                    fontWeight: FontWeight.w600,
                    color: paperInk(context, slate),
                  ),
                ),
              ],
            ),
          ),
        ),
    ],
  );
}
