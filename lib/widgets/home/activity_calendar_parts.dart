part of 'activity_calendar.dart';

class _WeekdayLabels extends StatelessWidget {
  const _WeekdayLabels({required this.days, required this.compact});

  final List<ActivityDay> days;
  final bool compact;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      for (final day in days)
        Expanded(
          child: Text(
            ActivityCalendar._weekdays[day.date.weekday - 1],
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: 'IBMPlexMono',
              fontSize: compact ? 8 : tabletTextSize(context, 10),
              fontWeight: FontWeight.w700,
              color: paperInk(context, slate),
            ),
          ),
        ),
    ],
  );
}

class _WeekTrack extends StatelessWidget {
  const _WeekTrack({
    required this.days,
    required this.compact,
    required this.today,
  });

  final List<ActivityDay> days;
  final bool compact;
  final DateTime today;

  @override
  Widget build(BuildContext context) {
    final eink = isEink(context);
    return Container(
      height: compact ? 39 : 50,
      padding: EdgeInsets.all(compact ? 2 : 3),
      decoration: BoxDecoration(
        color: eink ? Colors.white : const Color(0xFFF4EEDF),
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: eink ? Colors.black : rule),
      ),
      child: Row(
        children: [
          for (final day in days)
            Expanded(
              child: Semantics(
                label: _dayLabel(day, isToday: day.date == today),
                child: _PaperDay(
                  day: day,
                  compact: compact,
                  isToday: day.date == today,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

String _dayLabel(ActivityDay day, {required bool isToday}) {
  final today = isToday ? ', today' : '';
  final reading = day.read ? 'reading complete' : 'no reading';
  final practice = day.learned ? 'practice complete' : 'no practice';
  return '${day.date.day}$today, $reading, $practice';
}

class _ActivityKey extends StatelessWidget {
  const _ActivityKey();

  @override
  Widget build(BuildContext context) => const Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      _KeySwatch(icon: _readIcon, label: 'READ'),
      SizedBox(width: 10),
      _KeySwatch(icon: _practiceIcon, label: 'PRACTICE'),
    ],
  );
}

class _KeySwatch extends StatelessWidget {
  const _KeySwatch({required this.icon, required this.label});

  final String icon;
  final String label;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      _activityIcon(context, icon, isEink(context) ? 16 : 22),
      const SizedBox(width: 4),
      Text(
        label,
        style: TextStyle(
          fontFamily: 'IBMPlexMono',
          fontSize: 8,
          fontWeight: FontWeight.w700,
          letterSpacing: .6,
          color: paperInk(context, slate),
        ),
      ),
    ],
  );
}
