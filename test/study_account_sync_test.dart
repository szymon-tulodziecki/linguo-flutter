import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:linguo/data/captured_word.dart';
import 'package:linguo/data/study_word_row.dart';
import 'package:linguo/services/study_account.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class FakeStudyServer {
  Map<String, dynamic>? account;
  final words = <String, Map<String, dynamic>>{};
  final calls = <Map<String, dynamic>>[];
  late final HttpServer server;

  static String identityOf(Map<String, dynamic> row) => [
    row['book_id'] ?? row['book_title'] ?? 'unassigned',
    row['source_language'],
    row['target_language'],
    row['word'],
  ].join('|');

  Future<void> _fail(HttpResponse response, String code) async {
    response.statusCode = 400;
    response.write(jsonEncode({'code': code, 'message': 'refused'}));
    await response.close();
  }

  Future<SupabaseClient> start() async {
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    server.listen((request) async {
      final response = request.response;
      response.headers.contentType = ContentType.json;
      final path = request.uri.path;
      if (path.endsWith('/reading_progress')) {
        response.write('[]');
      } else if (path.endsWith('/rpc/load_study')) {
        final rows = words.values.toList()
          ..sort((a, b) => (a['added_at'] as String).compareTo(b['added_at']));
        response.write(
          jsonEncode({
            'revision': account?['revision'] ?? 0,
            'preferences': account?['preferences'] ?? {},
            'words': rows,
          }),
        );
      } else if (path.endsWith('/rpc/save_study_edit')) {
        final params = jsonDecode(
          await utf8.decoder.bind(request).join(),
        ) as Map<String, dynamic>;
        calls.add(params);
        final expected = params['expected_revision'] as int;
        final preferences = params['new_preferences'];
        if (preferences != null) {
          if ((expected == 0) != (account == null) ||
              (account != null && account!['revision'] != expected)) {
            return _fail(response, '40001');
          }
          account = {'revision': expected + 1, 'preferences': preferences};
        }
        final upserts = (params['upserts'] as List)
            .cast<Map<String, dynamic>>();
        for (final row in upserts) {
          final stored = words[identityOf(row)];
          if (stored?['version'] != row['version']) {
            return _fail(response, '40001');
          }
        }
        for (final identity in params['deletes'] as List) {
          words.remove(identity);
        }
        final versions = <String, int>{};
        for (final row in upserts) {
          final identity = identityOf(row);
          final version = (words[identity]?['version'] as int? ?? 0) + 1;
          words[identity] = {...row, 'identity': identity, 'version': version};
          versions[identity] = version;
        }
        response.write(
          jsonEncode({
            'revision': account?['revision'] ?? 0,
            'versions': versions,
          }),
        );
      }
      await response.close();
    });
    return SupabaseClient('http://127.0.0.1:${server.port}', 'test-key');
  }
}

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
    client.dispose();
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
        throwsA(isA<PostgrestException>()),
      );
      expect(second.preferences.einkMode, isTrue);
      await second.preferences.setCompactInterface(true);
      await expectLater(
        first.preferences.setRetypeMistakes(false),
        throwsA(isA<PostgrestException>()),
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
      throwsA(isA<PostgrestException>()),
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
