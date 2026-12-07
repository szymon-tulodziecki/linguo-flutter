import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:linguo/data/captured_word.dart';
import 'package:linguo/services/study_account.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  test(
    'a stale device reloads and retries without losing the first edit',
    () async {
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      addTearDown(() => server.close(force: true));
      Map<String, dynamic>? row;
      server.listen((request) async {
        final response = request.response;
        response.headers.contentType = ContentType.json;
        switch (request.method) {
          case 'GET' when request.uri.path.endsWith('/reading_progress'):
            response.write('[]');
          case 'GET':
            response.write(jsonEncode([?row]));
          case 'POST':
            final data = jsonDecode(
              await utf8.decoder.bind(request).join(),
            ) as Map<String, dynamic>;
            if (row != null) {
              response.statusCode = 409;
              response.write(
                jsonEncode({'code': '23505', 'message': 'duplicate account'}),
              );
            } else {
              row = data;
              response.statusCode = 201;
            }
          case 'PATCH':
            final data = jsonDecode(
              await utf8.decoder.bind(request).join(),
            ) as Map<String, dynamic>;
            if (request.uri.queryParameters['revision'] ==
                'eq.${row?['revision']}') {
              row = data;
              response.write(
                jsonEncode([
                  {'revision': data['revision']},
                ]),
              );
            } else {
              response.write('[]');
            }
        }
        await response.close();
      });
      final client = SupabaseClient(
        'http://127.0.0.1:${server.port}',
        'test-key',
      );
      addTearDown(client.dispose);
      final first = StudyAccount(client, 'account');
      final second = StudyAccount(client, 'account');
      await Future.wait([first.load(), second.load()]);
      final word = CapturedWord(
        word: 'book',
        sentence: '',
        addedAt: DateTime(2026),
        due: DateTime(2026),
      );
      await first.edit((store, _) => store.add(word));
      await expectLater(
        second.preferences.setEinkMode(true),
        throwsA(isA<PostgrestException>()),
      );
      expect(second.words.single.identity, word.identity);
      expect(second.preferences.einkMode, isFalse);
      await second.preferences.setEinkMode(true);
      await expectLater(
        first.preferences.setCompactInterface(true),
        throwsStateError,
      );
      expect(first.preferences.einkMode, isTrue);
      await first.preferences.setCompactInterface(true);
      final reopened = StudyAccount(client, 'account');
      await reopened.load();
      expect(reopened.words.single.identity, word.identity);
      expect(reopened.preferences.einkMode, isTrue);
      expect(reopened.preferences.compactInterface, isTrue);
    },
  );
}
