part of 'activity_calendar.dart';

const _readIcon = 'reading.svg';
const _practiceIcon = 'vocabulary.svg';
const _bothIcon = 'reading_vocabulary.svg';
const _plannedIcon = 'planned.svg';

Widget _activityIcon(BuildContext context, String icon, double size) =>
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
      _bothIcon
    else if (day.read)
      _readIcon
    else if (day.learned)
      _practiceIcon,
    if (day.planned != null) _plannedIcon,
  ];

  BoxDecoration? _border(bool eink) {
    if (!isToday && !isSelected) return null;
    final color = isToday && !eink ? coral : Colors.black;
    return BoxDecoration(
      border: Border.all(width: isToday ? 2 : 1, color: color),
      borderRadius: BorderRadius.circular(24),
    );
  }

  @override
  Widget build(BuildContext context) {
    final eink = isEink(context);
    final icons = _icons;
    return Container(
      alignment: Alignment.center,
      padding: const EdgeInsets.all(2),
      decoration: _border(eink),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Column(
          mainAxisSize: MainAxisSize.min,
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
                  for (final icon in icons) _activityIcon(context, icon, 22),
                ],
              ),
          ],
        ),
      ),
    );
  }
}
