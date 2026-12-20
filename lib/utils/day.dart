DateTime dayOf(DateTime time) {
  final local = time.toLocal();
  return DateTime(local.year, local.month, local.day);
}

int dayNumber(DateTime time) {
  final local = time.toLocal();
  return DateTime.utc(
    local.year,
    local.month,
    local.day,
  ).difference(_firstDay).inDays;
}

DateTime dayNumbered(int number) {
  final day = _firstDay.add(Duration(days: number));
  return DateTime(day.year, day.month, day.day);
}

final _firstDay = DateTime.utc(1970);

DateTime daysAfter(DateTime day, int days) =>
    DateTime(day.year, day.month, day.day + days);

DateTime monthOf(DateTime time) {
  final local = time.toLocal();
  return DateTime(local.year, local.month);
}

DateTime monthsAfter(DateTime month, int months) =>
    DateTime(month.year, month.month + months);

List<DateTime> daysOfMonth(DateTime month) => [
  for (
    var day = DateTime(month.year, month.month);
    day.month == month.month;
    day = daysAfter(day, 1)
  )
    day,
];

String dayName(DateTime day) =>
    '${day.year.toString().padLeft(4, '0')}-${_twoDigits(day.month)}-'
    '${_twoDigits(day.day)}';

typedef ClockTime = ({int hour, int minute});

DateTime momentOf(DateTime day, ClockTime time) =>
    DateTime(day.year, day.month, day.day, time.hour, time.minute);

String clockName(ClockTime time) =>
    '${_twoDigits(time.hour)}:${_twoDigits(time.minute)}';

ClockTime? clockNamed(Object? name) {
  final match = name is String
      ? RegExp(r'^([01]\d|2[0-3]):([0-5]\d)$').firstMatch(name)
      : null;
  return match == null
      ? null
      : (hour: int.parse(match[1]!), minute: int.parse(match[2]!));
}

String _twoDigits(int number) => number.toString().padLeft(2, '0');
