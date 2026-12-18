part of 'activity_calendar.dart';

const _readIcon = 'reading.svg';
const _practiceIcon = 'vocabulary.svg';
const _bothIcon = 'reading_vocabulary.svg';

Widget _activityIcon(BuildContext context, String icon, double size) =>
    SvgPicture.asset(
      'assets/icons/activity/${isEink(context) ? 'eink' : 'color'}/$icon',
      width: size,
      height: size,
    );

class _PaperDay extends StatelessWidget {
  const _PaperDay({
    required this.day,
    required this.compact,
    required this.isToday,
  });

  final ActivityDay day;
  final bool compact;
  final bool isToday;

  String get _icon {
    if (day.read && day.learned) return _bothIcon;
    return day.read ? _readIcon : _practiceIcon;
  }

  BoxDecoration? _todayBorder(bool eink) {
    if (!isToday) return null;
    final color = eink ? Colors.black : coral;
    return BoxDecoration(
      border: Border.all(width: 2, color: color),
      borderRadius: BorderRadius.circular(24),
    );
  }

  Widget _dateWithIcon(BuildContext context, bool eink) => FittedBox(
    fit: BoxFit.scaleDown,
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          '${day.date.day}',
          style: TextStyle(
            fontSize: compact ? 11 : 14,
            height: 1.2,
            fontWeight: day.active ? FontWeight.w800 : FontWeight.w500,
            color: eink ? Colors.black : const Color(0xFF986C2F),
          ),
        ),
        if (day.active) _activityIcon(context, _icon, compact ? 16 : 20),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    final eink = isEink(context);
    return Container(
      height: double.infinity,
      alignment: Alignment.center,
      padding: const EdgeInsets.symmetric(horizontal: 2),
      decoration: _todayBorder(eink),
      child: !eink && day.active
          ? _activityIcon(context, _icon, compact ? 26 : 36)
          : _dateWithIcon(context, eink),
    );
  }
}
