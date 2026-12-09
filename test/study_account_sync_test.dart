import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:linguo/data/captured_word.dart';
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

  Future<SupabaseClient> start() async {
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    server.listen((request) async {
      final response = request.response;
      response.headers.contentType = ContentType.json;
      final path = request.uri.path;
      if (request.method == 'GET' && path.endsWith('/reading_progress')) {
        response.write('[]');
      } else if (request.method == 'GET' && path.endsWith('/study_words')) {
        final rows = words.values.toList()
          ..sort((a, b) => (a['added_at'] as String).compareTo(b['added_at']));
        response.write(jsonEncode(rows));
      } else if (request.method == 'GET') {
        response.write(jsonEncode(account));
      } else if (path.endsWith('/rpc/save_study_edit')) {
        final params = jsonDecode(
          await utf8.decoder.bind(request).join(),
        ) as Map<String, dynamic>;
        calls.add(params);
        final expected = params['expected_revision'] as int;
        var saved = expected;
        final preferences = params['new_preferences'];
        if (preferences != null) {
          if (expected == 0 && account != null) {
            response.statusCode = 409;
            response.write(jsonEncode({'code': '23505', 'message': 'exists'}));
            await response.close();
            return;
          }
          if (expected != 0 && account?['revision'] != expected) {
            response.statusCode = 400;
            response.write(
              jsonEncode({'code': '40001', 'message': 'changed elsewhere'}),
            );
            await response.close();
            return;
          }
          saved = expected + 1;
          account = {'revision': saved, 'preferences': preferences};
        }
        for (final identity in params['deletes'] as List) {
          words.remove(identity);
        }
        for (final row in (params['upserts'] as List).cast<Map>()) {
          final data = Map<String, dynamic>.from(row);
          words[identityOf(data)] = data;
        }
        response.write(jsonEncode(saved));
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
}
