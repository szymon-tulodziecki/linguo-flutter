part of 'activity_calendar.dart';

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
              style: TextStyle(
                fontFamily: 'IBMPlexMono',
                fontSize: tabletTextSize(context, 10),
                fontWeight: FontWeight.w700,
                color: paperInk(context, slate),
              ),
            ),
          ),
      ],
    ),
  );
}

class _WeekTrack extends StatelessWidget {
  const _WeekTrack({
    required this.days,
    required this.today,
    required this.selected,
    required this.onSelect,
  });

  final List<ActivityDay?> days;
  final DateTime today;
  final DateTime? selected;
  final ValueChanged<DateTime>? onSelect;

  @override
  Widget build(BuildContext context) {
    final eink = isEink(context);
    return Material(
      color: eink ? Colors.white : const Color(0xFFF4EEDF),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(28),
        side: BorderSide(color: eink ? Colors.black : rule),
      ),
      clipBehavior: Clip.antiAlias,
      child: SizedBox(
        height: 54,
        child: Padding(
          padding: const EdgeInsets.all(3),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final day in days)
                Expanded(
                  child: day == null ? const SizedBox.shrink() : _cell(day),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _cell(ActivityDay day) {
    final isToday = day.date == today;
    final isSelected = day.date == selected;
    final select = onSelect;
    return Semantics(
      label: _dayLabel(day, isToday: isToday),
      button: select != null,
      selected: isSelected,
      excludeSemantics: true,
      onTap: select == null ? null : () => select(day.date),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: select == null ? null : () => select(day.date),
        child: _PaperDay(day: day, isToday: isToday, isSelected: isSelected),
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
  const _ActivityKey();

  @override
  Widget build(BuildContext context) => const Wrap(
    spacing: 14,
    runSpacing: 6,
    children: [
      _KeySwatch(icon: _readIcon, label: 'READ'),
      _KeySwatch(icon: _practiceIcon, label: 'PRACTICE'),
      _KeySwatch(icon: _plannedIcon, label: 'PLANNED'),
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
          fontSize: 9,
          fontWeight: FontWeight.w700,
          letterSpacing: .6,
          color: paperInk(context, slate),
        ),
      ),
    ],
  );
}
