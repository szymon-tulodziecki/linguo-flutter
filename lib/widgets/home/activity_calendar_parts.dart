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
          for (var index = 0; index < days.length; index++)
            Expanded(
              child: _TrackDay(
                day: days[index],
                compact: compact,
                isToday: days[index].date == today,
                joinsLeft: index > 0 && days[index - 1].active,
                joinsRight: index < days.length - 1 && days[index + 1].active,
              ),
            ),
        ],
      ),
    );
  }
}

class _TrackDay extends StatelessWidget {
  const _TrackDay({
    required this.day,
    required this.compact,
    required this.isToday,
    required this.joinsLeft,
    required this.joinsRight,
  });

  final ActivityDay day;
  final bool compact;
  final bool isToday;
  final bool joinsLeft;
  final bool joinsRight;

  @override
  Widget build(BuildContext context) {
    final eink = isEink(context);
    final activeColor = day.read && day.learned
        ? ink
        : day.learned
        ? coral
        : teal;
    const radius = Radius.circular(24);

    return Semantics(
      label:
          '${day.date.day}${isToday ? ', today' : ''}, ${day.read ? 'reading complete' : 'no reading'}, ${day.learned ? 'practice complete' : 'no practice'}',
      child: eink
          ? _PaperDay(day: day, compact: compact, isToday: isToday)
          : AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              height: double.infinity,
              decoration: day.active
                  ? BoxDecoration(
                      color: activeColor,
                      borderRadius: BorderRadius.horizontal(
                        left: joinsLeft ? Radius.zero : radius,
                        right: joinsRight ? Radius.zero : radius,
                      ),
                    )
                  : null,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  if (isToday) _TodayRing(active: day.active, compact: compact),
                  Text(
                    '${day.date.day}',
                    style: TextStyle(
                      fontSize: compact ? 11 : tabletTextSize(context, 14),
                      fontWeight: FontWeight.w800,
                      color: day.active
                          ? Colors.white
                          : const Color(0xFF986C2F),
                    ),
                  ),
                  if (day.active)
                    Positioned(
                      bottom: compact ? 2 : 4,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _SignalDot(on: day.read),
                          const SizedBox(width: 3),
                          _SignalDot(on: day.learned),
                        ],
                      ),
                    ),
                ],
              ),
            ),
    );
  }
}

class _TodayRing extends StatelessWidget {
  const _TodayRing({required this.active, required this.compact});

  final bool active;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final color = active ? Colors.white : coral;
    return Container(
      width: compact ? 27 : 36,
      height: compact ? 27 : 36,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: color, width: active ? 1.5 : 2),
      ),
    );
  }
}

class _SignalDot extends StatelessWidget {
  const _SignalDot({required this.on});

  final bool on;

  @override
  Widget build(BuildContext context) => Container(
    width: 3,
    height: 3,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      color: on ? Colors.white : Colors.white38,
    ),
  );
}

class _ActivityKey extends StatelessWidget {
  const _ActivityKey();

  @override
  Widget build(BuildContext context) => const Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      _KeySwatch(color: teal, icon: _readIcon, label: 'READ'),
      SizedBox(width: 10),
      _KeySwatch(color: coral, icon: _practiceIcon, label: 'PRACTICE'),
    ],
  );
}

class _KeySwatch extends StatelessWidget {
  const _KeySwatch({
    required this.color,
    required this.icon,
    required this.label,
  });

  final Color color;
  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      if (isEink(context))
        Icon(icon, size: 16, color: Colors.black)
      else
        Container(
          width: 14,
          height: 5,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(4),
          ),
        ),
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
