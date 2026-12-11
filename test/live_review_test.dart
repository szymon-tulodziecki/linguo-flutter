import 'package:flutter_test/flutter_test.dart';
import 'package:linguo/data/captured_word.dart';
import 'package:linguo/data/study_word_row.dart';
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
      client.dispose();
      await fake.server.close(force: true);
    });

    test('a word row without its generated identity is matched', () async {
      final account = StudyAccount(client, 'user');
      await account.load();
      await account.edit((store, _) => store.add(apple));
      final row = apple.toRow();
      expect(account.isNews('study_words', {...row, 'version': 1}), isFalse);
      expect(account.isNews('study_words', {...row, 'version': 2}), isTrue);
    });

    test(
      'a stale review after a reload keeps the other device\'s review',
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
