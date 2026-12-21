part of 'activity_calendar.dart';

const readActivityIcon = 'reading.svg';
const practiceActivityIcon = 'vocabulary.svg';
const bothActivityIcon = 'reading_vocabulary.svg';
const plannedActivityIcon = 'planned.svg';

Widget activityIcon(BuildContext context, String icon, double size) =>
    SvgPicture.asset(
      'assets/icons/activity/${isEink(context) ? 'eink' : 'color'}/$icon',
      width: size,
      height: size,
    );

class _PaperDay extends StatelessWidget {
  const _PaperDay({
    required this.day,
    required this.isToday,
    required this.isSelected,
  });

  final ActivityDay day;
  final bool isToday;
  final bool isSelected;

  List<String> get _icons => [
    if (day.read && day.learned)
      bothActivityIcon
    else if (day.read)
      readActivityIcon
    else if (day.learned)
      practiceActivityIcon,
    if (day.planned != null) plannedActivityIcon,
  ];

  BoxDecoration? _border(bool eink, {required bool dense}) {
    if (!isToday && !isSelected) return null;
    final color = isToday && !eink ? coral : Colors.black;
    return BoxDecoration(
      border: Border.all(width: isToday ? 2 : 1, color: color),
      borderRadius: BorderRadius.circular(dense ? 24 : 12),
    );
  }

  @override
  Widget build(BuildContext context) {
    final eink = isEink(context);
    final dense = isCompactEink(context);
    final icons = _icons;
    return Container(
      alignment: Alignment.center,
      padding: EdgeInsets.all(dense ? 1 : 2),
      decoration: _border(eink, dense: dense),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Flex(
          direction: dense ? Axis.horizontal : Axis.vertical,
          mainAxisSize: MainAxisSize.min,
          spacing: dense ? 2 : 0,
          children: [
            Text(
              '${day.date.day}',
              style: TextStyle(
                fontSize: 14,
                height: 1.2,
                fontWeight: icons.isEmpty ? FontWeight.w500 : FontWeight.w800,
                color: eink ? Colors.black : const Color(0xFF76521F),
              ),
            ),
            if (icons.isNotEmpty)
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (final icon in icons)
                    activityIcon(context, icon, dense ? 16 : 22),
                ],
              ),
          ],
        ),
      ),
    );
  }
}
