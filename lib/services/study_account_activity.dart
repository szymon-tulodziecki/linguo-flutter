part of 'study_account.dart';

extension StudyAccountActivity on StudyAccount {
  Future<void> savePractice(
    CapturedWord word,
    ReviewMode mode, {
    required DateTime at,
    bool? correct,
  }) async {
    _ensureOpen();
    await client?.rpc<void>(
      'save_practice_answer',
      params: {
        'word_identity': word.identity,
        'answered_at': at.toUtc().toIso8601String(),
        'correct': correct,
        'mode': mode.name,
      },
    );
    (_practised[dayOf(at)] ??= {}).add(word.identity);
  }

  Map<DateTime, Set<String>> get practised => Map.unmodifiable(_practised);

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
