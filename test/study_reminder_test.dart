import 'package:flutter_test/flutter_test.dart';
import 'package:linguo/data/captured_word.dart';
import 'package:linguo/data/collection_options.dart';
import 'package:linguo/data/learning_path.dart';
import 'package:linguo/data/review_algorithm.dart';
import 'package:linguo/data/sm2_card.dart';
import 'package:linguo/data/study_plan.dart';
import 'package:linguo/data/study_reminder.dart';
import 'package:linguo/services/review_scheduler.dart';
import 'package:linguo/utils/day.dart';

final now = DateTime(2026, 12, 17, 12);
const ({int hour, int minute}) evening = (hour: 18, minute: 30);

CapturedWord word(String spelling, {int dueInDays = 0, int reps = 0}) =>
    CapturedWord(
      word: spelling,
      translation: 'x',
      sentence: '',
      addedAt: DateTime(2026, 12),
      due: now.add(Duration(days: dueInDays)),
      reps: reps,
      fsrsState: reps == 0 ? 1 : 2,
      stability: reps == 0 ? null : 5,
      difficulty: reps == 0 ? null : 5,
      lastReview: reps == 0 ? null : now.subtract(const Duration(days: 3)),
    );

LearningPath pathOf(List<CapturedWord> words, int size) =>
    LearningPath.of(words, optionsFor: (_) => CollectionOptions(size: size));

List<StudyReminder> upcoming(
  List<CapturedWord> words, {
  DateTime? at,
  int perDay = 20,
}) => StudyReminder.upcoming(
  pathOf(words, perDay),
  now: at ?? now,
  time: evening,
  review: ReviewScheduler.expected,
);

void main() {
  for (final algorithm in ReviewAlgorithm.values) {
    test('reminders fall on the days planned by ${algorithm.label}', () {
      final words = [
        for (final spelling in ['whale', 'sea', 'ship'])
          word(spelling).scheduledBy(algorithm),
      ];
      final days = StudyPlan.forecast(
        pathOf(words, 2),
        now: now,
        until: daysAfter(dayOf(now), StudyReminder.horizon),
        review: ReviewScheduler.expected,
      ).days.keys.take(StudyReminder.limit);
      final reminders = upcoming(words, perDay: 2);
      expect(
        reminders
            .where((reminder) => !reminder.afterMissedDay)
            .map((reminder) => dayOf(reminder.at)),
        days,
      );
      expect(
        reminders.every((r) => r.at.hour == 18 && r.at.minute == 30),
        isTrue,
      );
    });
  }

  test('reminders stop after fourteen planned days within ninety days', () {
    final plan = StudyPlan.forecast(
      pathOf([
        for (var i = 0; i < 20; i++) word('word$i', dueInDays: i * 6, reps: 2),
      ], 20),
      now: now,
      until: daysAfter(dayOf(now), 130),
      review: ReviewScheduler.expected,
    );
    final times = StudyReminder.times(plan, now: now, time: evening);
    expect(times, hasLength(StudyReminder.limit));
    expect(
      StudyReminder.times(
        plan,
        now: now.add(const Duration(days: 60)),
        time: evening,
      ).last.isAfter(DateTime(2027, 5, 17)),
      isFalse,
    );
  });

  test('a reminder time that has passed today is left out', () {
    final reminders = upcoming([word('whale')], at: DateTime(2026, 12, 17, 19));
    expect(reminders.first.at, DateTime(2026, 12, 18, 18, 30));
  });

  test('a later reminder counts the words left when nothing is practised', () {
    final reminders = upcoming([
      word('whale'),
      word('sea'),
      word('ship', dueInDays: 1, reps: 2),
    ]);
    expect((reminders[0].reviews, reminders[0].fresh), (0, 2));
    expect((reminders[1].reviews, reminders[1].fresh), (1, 2));
  });

  for (final algorithm in ReviewAlgorithm.values) {
    test('a missed day is followed by one reminder, ${algorithm.label}', () {
      final words = [
        for (final spelling in ['whale', 'sea'])
          word(spelling, reps: 4)
              .copyWith(
                stability: 30,
                sm2: Sm2Card(due: now, interval: 15, repetitions: 4),
              )
              .scheduledBy(algorithm),
      ];
      final reminders = upcoming(words);
      expect(reminders.first.at, DateTime(2026, 12, 17, 18, 30));
      expect(reminders.first.title, 'Time to practise 2 words');
      expect(reminders[1].at, DateTime(2026, 12, 18, 18, 30));
      expect(reminders[1].title, "Yesterday's words are waiting");
      expect(reminders[1].message, '2 reviews');
      expect(reminders.where((r) => r.afterMissedDay), hasLength(1));
      expect(
        reminders[2].at.isAfter(DateTime(2026, 12, 20)),
        isTrue,
        reason: 'the next planned day is later',
      );
    });
  }

  test('leaving after the reminder time brings a reminder tomorrow', () {
    final reminders = upcoming([
      word('whale', reps: 4).copyWith(stability: 30),
    ], at: DateTime(2026, 12, 17, 19));
    expect(reminders.first.at, DateTime(2026, 12, 18, 18, 30));
    expect(reminders.first.afterMissedDay, isTrue);
    expect(reminders.first.words, 1);
  });

  test('practising today takes back the reminder for tomorrow', () {
    final whale = word('whale', reps: 4).copyWith(stability: 30);
    final tomorrow = DateTime(2026, 12, 18, 18, 30);
    expect(upcoming([whale]).map((r) => r.at), contains(tomorrow));
    final practised = ReviewScheduler.grade(whale, true, at: now);
    final reminders = upcoming([practised]);
    expect(reminders.map((r) => r.at), isNot(contains(tomorrow)));
    expect(reminders.first.afterMissedDay, isFalse);
    expect(
      reminders[1].at,
      momentOf(daysAfter(reminders.first.at, 1), evening),
    );
    expect(reminders[1].afterMissedDay, isTrue);
  });

  test('a planned day after a missed one keeps its own reminder', () {
    final reminders = upcoming([
      word('whale'),
      word('ship', dueInDays: 1, reps: 2),
    ]);
    final tomorrow = reminders.where(
      (r) => dayOf(r.at) == DateTime(2026, 12, 18),
    );
    expect(tomorrow.single.title, 'Time to practise 2 words');
  });

  test('nothing is sent when no word is planned', () {
    expect(upcoming([word('whale', dueInDays: 200, reps: 4)]), isEmpty);
    expect(upcoming([]), isEmpty);
  });

  test('the message names reviews and new words', () {
    expect(plannedWords(reviews: 1, fresh: 0), '1 review');
    expect(plannedWords(reviews: 8, fresh: 4), '8 reviews and 4 new words');
  });
}
