import 'package:flutter_test/flutter_test.dart';
import 'package:linguo/data/captured_word.dart';
import 'package:linguo/data/reading_progress.dart';
import 'package:linguo/services/review_scheduler.dart';
import 'package:linguo/services/study_account.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'support/fake_study_server.dart';

void main() {
  group('with a server', () {
    late FakeStudyServer fake;
    late SupabaseClient client;
    final apple = CapturedWord(
      word: 'apple',
      translation: 'jabłko',
      sentence: '',
      addedAt: DateTime(2026),
      due: DateTime(2026),
    );

    setUp(() async {
      fake = FakeStudyServer();
      client = await fake.start();
    });
    tearDown(() async {
      await client.dispose();
      await fake.server.close(force: true);
    });

    test('a word row is matched by its id', () async {
      final account = StudyAccount(client, 'user');
      await account.load();
      await account.edit((store, _) => store.add(apple));
      final id = fake.words.values.single['id'];
      expect(account.isNews('words', {'id': id, 'version': 1}), isFalse);
      expect(account.isNews('words', {'id': id, 'version': 2}), isTrue);
      expect(account.isNews('words', {'id': 'other', 'version': 1}), isTrue);
    });

    test('progress is matched by its book id', () async {
      final account = StudyAccount(client, 'user');
      await account.load();
      const progress = ReadingProgress(bookKey: 'book', chapter: 2);
      await account.saveProgress(progress);
      final row = {...progress.toRow(), 'book_id': 'book-book'}
        ..remove('book_key');
      expect(account.isNews('reading_progress', row), isFalse);
      expect(
        account.isNews('reading_progress', {...row, 'chapter': 3}),
        isTrue,
      );
      expect(
        account.isNews('reading_progress', {...row, 'book_id': 'other'}),
        isTrue,
      );
      final reloaded = StudyAccount(client, 'user');
      await reloaded.load();
      expect(reloaded.isNews('reading_progress', row), isFalse);
    });

    test(
      "a stale review after a reload keeps the other device's review",
      () async {
        final first = StudyAccount(client, 'user');
        final second = StudyAccount(client, 'user');
        await first.load();
        await first.edit((store, _) => store.add(apple));
        await second.load();
        final stale = first.words.single;
        await second.edit(
          (store, _) => store.saveReview(
            ReviewScheduler.grade(second.words.single, false),
          ),
        );
        await first.refresh();
        await first.edit(
          (store, _) => store.saveReview(ReviewScheduler.grade(stale, true)),
        );
        final reopened = StudyAccount(client, 'user');
        await reopened.load();
        expect(reopened.words.single.reps, 1);
        expect(reopened.words.single.lapses, 1);
      },
    );
  });
}
