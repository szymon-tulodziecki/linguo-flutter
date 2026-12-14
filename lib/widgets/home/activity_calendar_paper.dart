part of 'activity_calendar.dart';

const _icons = 'assets/icons/activity/eink';
const _readIcon = '$_icons/reading.svg';
const _practiceIcon = '$_icons/vocabulary.svg';
const _bothIcon = '$_icons/reading_vocabulary.svg';

Widget _activityIcon(String asset, double size) =>
    SvgPicture.asset(asset, width: size, height: size);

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

  @override
  Widget build(BuildContext context) {
    final iconSize = compact ? 16.0 : 20.0;
    return Container(
      height: double.infinity,
      alignment: Alignment.center,
      padding: const EdgeInsets.symmetric(horizontal: 2),
      decoration: isToday
          ? BoxDecoration(
              border: Border.all(width: 2),
              borderRadius: BorderRadius.circular(24),
            )
          : null,
      child: FittedBox(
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
                color: Colors.black,
              ),
            ),
            if (day.active) _activityIcon(_icon, iconSize),
          ],
        ),
      ),
    );
  }
}
