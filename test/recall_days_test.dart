import 'package:flutter_test/flutter_test.dart';
import 'package:linguo/data/captured_word.dart';
import 'package:linguo/services/review_scheduler.dart';
import 'package:linguo/services/study_account.dart';
import 'package:linguo/services/study_preferences.dart';
import 'package:linguo/utils/day.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'support/fake_study_server.dart';

CapturedWord word() => CapturedWord(
  word: 'ship',
  translation: 'statek',
  sentence: '',
  bookTitle: 'Moby-Dick',
  addedAt: DateTime(2026, 12),
  due: DateTime(2026, 12),
);

void main() {
  test('the first answer of a day decides whether the day counts', () {
    final late = DateTime(2026, 12, 1, 23, 59);
    final early = DateTime(2026, 12, 2, 0, 1);
    final later = DateTime(2026, 12, 3, 9);
    var ship = ReviewScheduler.grade(word(), false, at: late);
    expect(ship.recallDays, isEmpty);
    ship = ReviewScheduler.grade(ship, true, at: late);
    expect(ship.recallDays, isEmpty);
    ship = ReviewScheduler.grade(ship, true, at: early);
    ship = ReviewScheduler.grade(ship, true, at: early);
    expect(ship.recallDays, {dayNumber(early)});
    ship = ReviewScheduler.grade(ship, false, at: early);
    expect(ship.recallDays, {dayNumber(early)});
    ship = ReviewScheduler.grade(ship, true, at: later);
    expect(ship.recallDays, {dayNumber(early), dayNumber(later)});
  });

  test('a word in another language starts without days', () {
    final ship = ReviewScheduler.grade(word(), true, at: DateTime(2026, 12));
    expect(ship.inLanguage('de', DateTime(2026, 12, 2)).recallDays, isEmpty);
  });

  group('two devices', () {
    late FakeStudyServer fake;
    late SupabaseClient client;
    setUp(() async {
      fake = FakeStudyServer();
      client = await fake.start();
    });
    tearDown(() async {
      await client.dispose();
      await fake.server.close(force: true);
    });

    Future<StudyAccount> open() async {
      final account = StudyAccount(client, 'account');
      await account.load();
      return account;
    }

    Future<CapturedWord> review(
      StudyAccount account,
      int day, {
      bool known = true,
      CapturedWord? card,
    }) => account.edit((store, _) async {
      final graded = ReviewScheduler.grade(
        card ?? account.words.single,
        known,
        at: DateTime(2026, 12, day, 20),
      );
      await store.saveReview(graded);
      return graded;
    });
    bool canBeMarked(StudyAccount account) =>
        account.preferences.path(account.words).current!.canBeMarkedLearned;

    test('both know the days with a right answer', () async {
      final phone = await open();
      await phone.edit((store, _) => store.add(word()));
      for (final (day, known) in [
        (1, true),
        (1, true),
        (2, false),
        (3, true),
      ]) {
        await review(phone, day, known: known);
      }
      final tablet = await open();
      expect(tablet.words.single.recallDays, phone.words.single.recallDays);
      expect(tablet.words.single.recallDays, hasLength(2));
      expect(canBeMarked(tablet), isFalse);

      await review(tablet, 4);
      expect(canBeMarked(tablet), isTrue);
      await phone.refresh();
      expect(canBeMarked(phone), isTrue);
    });

    test('an answer to an older card loses no day', () async {
      final phone = await open();
      await phone.edit((store, _) => store.add(word()));
      final card = await review(phone, 1);
      await review(await open(), 2);
      await phone.refresh();

      final dropped = await review(phone, 2, known: false, card: card);
      expect(phone.words.single.lapses, 0);
      await review(phone, 3, card: dropped);

      final days = {
        for (final day in [1, 2, 3]) dayNumber(DateTime(2026, 12, day)),
      };
      for (final account in [phone, await open()]) {
        expect(account.words.single.recallDays, days);
        expect(account.words.single.lapses, 0);
        expect(canBeMarked(account), isTrue);
      }
    });

    test('a wrong answer to the current card is still a miss', () async {
      final phone = await open();
      await phone.edit((store, _) => store.add(word()));
      await review(phone, 1);
      await review(phone, 2, known: false);
      for (final account in [phone, await open()]) {
        expect(account.words.single.lapses, 1);
        expect(account.words.single.toRelearn, isTrue);
        expect(account.words.single.recallDays, hasLength(1));
      }
    });
  });
}
