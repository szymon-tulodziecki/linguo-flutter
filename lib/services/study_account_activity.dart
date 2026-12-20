part of 'study_account.dart';

extension StudyAccountActivity on StudyAccount {
  Future<ActivityHistory> loadActivity(DateTime month) async {
    _ensureOpen();
    final database = client;
    if (database == null) return const ActivityHistory();
    final days = daysOfMonth(month);
    final row = await database.rpc<Map<String, dynamic>>(
      'load_activity',
      params: {
        'first_day': dayName(days.first),
        'day_starts': [
          for (final day in [...days, daysAfter(days.last, 1)])
            day.toUtc().toIso8601String(),
        ],
      },
    );
    return ActivityHistory.fromRow(row);
  }
}
