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
  Widget build(BuildContext context) =>
      isCompactEink(context) ? _track(context) : _squares(context);

  Widget _squares(BuildContext context) {
    final line = _gridLine(context);
    return Row(
      children: [
        for (final (index, day) in days.indexed)
          Expanded(
            child: DecoratedBox(
              decoration: BoxDecoration(
                border: Border(left: index == 0 ? BorderSide.none : line),
              ),
              child: Padding(
                padding: const EdgeInsets.all(4),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 46),
                    child: AspectRatio(
                      aspectRatio: 1,
                      child: day == null
                          ? const SizedBox.shrink()
                          : _square(context, day),
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _square(BuildContext context, ActivityDay day) {
    final eink = isEink(context);
    final active = day.read || day.learned || day.planned != null;
    const shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.all(Radius.circular(12)),
    );
    return Material(
      color: switch ((eink, active)) {
        (true, _) => Colors.white,
        (false, true) => const Color(0xFFF1EAD8),
        (false, false) => Colors.transparent,
      },
      shape: eink
          ? shape.copyWith(side: const BorderSide(color: Colors.black))
          : shape,
      clipBehavior: Clip.antiAlias,
      child: _cell(day, shape),
    );
  }

  Widget _track(BuildContext context) {
    final eink = isEink(context);
    final textScaler = MediaQuery.textScalerOf(context);
    return Material(
      color: eink ? Colors.white : const Color(0xFFF4EEDF),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(28),
        side: BorderSide(color: eink ? Colors.black : rule),
      ),
      clipBehavior: Clip.antiAlias,
      child: SizedBox(
        height: math.max(28, textScaler.scale(28)),
        child: Padding(
          padding: const EdgeInsets.all(1),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final day in days)
                Expanded(
                  child: day == null
                      ? const SizedBox.shrink()
                      : _cell(day, const StadiumBorder()),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _cell(ActivityDay day, ShapeBorder shape) {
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
        customBorder: shape,
        onTap: select == null ? null : () => select(day.date),
        child: _PaperDay(day: day, isToday: isToday, isSelected: isSelected),
      ),
    );
  }
}

BorderSide _gridLine(BuildContext context) =>
    BorderSide(color: isEink(context) ? Colors.black : const Color(0xFFD9D4C4));

class _MonthGrid extends StatelessWidget {
  const _MonthGrid({
    required this.weeks,
    required this.today,
    required this.selected,
    required this.onSelect,
  });

  final List<List<ActivityDay?>> weeks;
  final DateTime today;
  final DateTime? selected;
  final ValueChanged<DateTime>? onSelect;

  @override
  Widget build(BuildContext context) {
    final line = _gridLine(context);
    const radius = BorderRadius.all(Radius.circular(12));
    return DecoratedBox(
      position: DecorationPosition.foreground,
      decoration: BoxDecoration(
        border: Border.fromBorderSide(line),
        borderRadius: radius,
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: Column(
          children: [
            for (final (index, week) in weeks.indexed)
              DecoratedBox(
                decoration: BoxDecoration(
                  border: Border(top: index == 0 ? BorderSide.none : line),
                ),
                child: _WeekTrack(
                  days: week,
                  today: today,
                  selected: selected,
                  onSelect: onSelect,
                ),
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
  const _ActivityKey({this.read, this.practised});

  final int? read;
  final int? practised;

  String _label(String activity, int? days) => days == null
      ? activity
      : '$activity ${counted(days, 'day').toUpperCase()}';

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 14,
    runSpacing: 6,
    children: [
      _KeySwatch(icon: readActivityIcon, label: _label('READ', read)),
      _KeySwatch(
        icon: practiceActivityIcon,
        label: _label('PRACTICE', practised),
      ),
      const _KeySwatch(icon: plannedActivityIcon, label: 'PLANNED'),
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
      activityIcon(context, icon, isEink(context) ? 16 : 22),
      const SizedBox(width: 4),
      Flexible(
        child: Text(
          label,
          style: TextStyle(
            fontFamily: 'IBMPlexMono',
            fontSize: 9,
            fontWeight: FontWeight.w700,
            letterSpacing: .6,
            color: paperInk(context, slate),
          ),
        ),
      ),
    ],
  );
}
