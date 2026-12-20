import 'package:flutter_test/flutter_test.dart';
import 'package:linguo/data/captured_word.dart';
import 'package:linguo/data/study_word_row.dart';
import 'package:linguo/services/study_account.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'support/fake_study_server.dart';

CapturedWord word(String spelling) => CapturedWord(
  word: spelling,
  sentence: '',
  addedAt: DateTime(2026, 1, 1, 12),
  due: DateTime(2026, 1, 2, 9, 30),
);

void main() {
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

  test('word edits from two devices never conflict', () async {
    final first = StudyAccount(client, 'account');
    final second = StudyAccount(client, 'account');
    await Future.wait([first.load(), second.load()]);
    await first.edit((store, _) => store.add(word('book')));
    await second.edit((store, _) => store.add(word('read')));
    expect(fake.calls.map((call) => call['new_preferences']), [null, null]);
    expect(fake.words.keys, hasLength(2));
    final reopened = StudyAccount(client, 'account');
    await reopened.load();
    expect(reopened.words.map((w) => w.word), ['book', 'read']);
    expect(reopened.words.first.due, DateTime(2026, 1, 2, 9, 30));
  });

  test('context fields survive a save and a reload', () async {
    final account = StudyAccount(client, 'account');
    await account.load();
    await account.edit(
      (store, _) => store.add(
        word('went').copyWith(
          translation: 'iść',
          translationSource: TranslationSource.context,
          lemma: 'go',
          studySentence: () => 'They went home.',
          sentenceTranslation: () => 'Oni *poszli* do domu.',
        ),
      ),
    );
    final row = fake.words.values.single;
    expect(row['translation_source'], 'context');
    expect(row['study_sentence'], 'They went home.');
    final reopened = StudyAccount(client, 'account');
    await reopened.load();
    final saved = reopened.words.single;
    expect(saved.translationSource, TranslationSource.context);
    expect(saved.lemma, 'go');
    expect(saved.studySentence, 'They went home.');
    expect(saved.sentenceTranslation, 'Oni *poszli* do domu.');
    expect(saved.captureKey, account.words.single.captureKey);
  });

  test('only changed words are sent, and removals are deletes', () async {
    final account = StudyAccount(client, 'account');
    await account.load();
    await account.edit((store, _) async {
      await store.add(word('book'));
      await store.add(word('read'));
    });
    await account.edit(
      (store, _) => store.update(word('book'), translation: 'książka'),
    );
    expect(fake.calls.last['upserts'], hasLength(1));
    await account.edit((store, _) => store.remove(word('read')));
    expect(fake.calls.last['upserts'], isEmpty);
    expect(fake.calls.last['deletes'], [word('read').identity]);
    await account.edit((store, _) async {});
    expect(fake.calls, hasLength(3));
  });

  test(
    'a stale device reloads after a settings conflict and keeps the first edit',
    () async {
      final first = StudyAccount(client, 'account');
      final second = StudyAccount(client, 'account');
      await Future.wait([first.load(), second.load()]);
      await first.preferences.setEinkMode(true);
      await expectLater(
        second.preferences.setCompactInterface(true),
        throwsA(
          isA<PostgrestException>().having((e) => e.code, 'code', '40001'),
        ),
      );
      expect(second.preferences.einkMode, isTrue);
      await second.preferences.setCompactInterface(true);
      await expectLater(
        first.preferences.setRetypeMistakes(false),
        throwsA(
          isA<PostgrestException>().having((e) => e.code, 'code', '40001'),
        ),
      );
      expect(first.preferences.compactInterface, isTrue);
      await first.preferences.setRetypeMistakes(false);
      final reopened = StudyAccount(client, 'account');
      await reopened.load();
      expect(reopened.preferences.einkMode, isTrue);
      expect(reopened.preferences.compactInterface, isTrue);
      expect(reopened.preferences.retypeMistakes, isFalse);
      expect(reopened.isNew, isFalse);
    },
  );

  test('a stale device cannot overwrite a word changed elsewhere', () async {
    final first = StudyAccount(client, 'account');
    final second = StudyAccount(client, 'account');
    await first.load();
    await first.edit((store, _) => store.add(word('book')));
    await second.load();
    await first.edit(
      (store, _) => store.update(word('book'), translation: 'książka'),
    );
    final reviewed = second.words.single.copyWith(reps: 1);
    await expectLater(
      second.edit((store, _) => store.saveReview(reviewed)),
      throwsA(isA<PostgrestException>().having((e) => e.code, 'code', '40001')),
    );
    expect(second.words.single.translation, 'książka');
    await second.edit(
      (store, _) => store.saveReview(second.words.single.copyWith(reps: 1)),
    );
    final reopened = StudyAccount(client, 'account');
    await reopened.load();
    expect(reopened.words.single.translation, 'książka');
    expect(reopened.words.single.reps, 1);
  });

  test('an account with words but no settings is not new', () async {
    final account = StudyAccount(client, 'account');
    await account.load();
    expect(account.isNew, isTrue);
    await account.edit((store, _) => store.add(word('book')));
    final reopened = StudyAccount(client, 'account');
    await reopened.load();
    expect(fake.account, isNull);
    expect(reopened.isNew, isFalse);
  });

  test('long context sentences are clipped to the stored limit', () async {
    final account = StudyAccount(client, 'account');
    await account.load();
    final long = CapturedWord(
      word: 'book',
      sentence: 'a' * (maxSentenceLength + 50),
      addedAt: DateTime(2026),
      due: DateTime(2026),
    );
    await account.edit((store, _) => store.add(long));
    expect(
      (fake.words.values.single['sentence'] as String).length,
      maxSentenceLength,
    );
  });
}
