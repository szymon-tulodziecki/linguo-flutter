import 'dart:convert';
import 'dart:io';

import 'package:supabase_flutter/supabase_flutter.dart';

class FakeStudyServer {
  Map<String, dynamic>? account;
  final words = <String, Map<String, dynamic>>{};
  final calls = <Map<String, dynamic>>[];
  final progress = <Map<String, dynamic>>[];
  final activityCalls = <Map<String, dynamic>>[];
  Map<String, dynamic> activity = {
    'practised': <String, int>{},
    'read': <String>[],
  };
  var _nextId = 0;
  bool offline = false;
  final refuse = <String>{};
  final unreachable = <String>{};
  late final HttpServer server;

  static String identityOf(Map<String, dynamic> row) => [
    row['book_id'] ?? row['book_title'] ?? 'unassigned',
    row['source_language'],
    row['target_language'],
    row['word'],
  ].join('|');

  Future<void> _fail(HttpResponse response, String code) async {
    response
      ..statusCode = 400
      ..write(jsonEncode({'code': code, 'message': 'refused'}));
    await response.close();
  }

  Future<SupabaseClient> start() async {
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    server.listen((request) async {
      final response = request.response;
      response.headers.contentType = ContentType.json;
      final path = request.uri.path;
      if (offline) {
        response.statusCode = 503;
      } else if (path.endsWith('/rpc/save_reading_progress')) {
        final params = jsonDecode(
          await utf8.decoder.bind(request).join(),
        ) as Map<String, dynamic>;
        final row = params['bookmark'] as Map<String, dynamic>;
        if (unreachable.contains(row['book_key'])) {
          return _fail(response, '08006');
        }
        if (refuse.contains(row['book_key'])) {
          return _fail(response, '23514');
        }
        progress
          ..removeWhere((saved) => saved['book_key'] == row['book_key'])
          ..add({...row, 'book_id': 'book-${row['book_key']}'});
        response.write(jsonEncode('book-${row['book_key']}'));
      } else if (path.endsWith('/rpc/rename_book')) {
        final params = jsonDecode(
          await utf8.decoder.bind(request).join(),
        ) as Map<String, dynamic>;
        final from = params['old_key'] as String;
        final to = params['new_key'] as String;
        final saved = account;
        if (saved != null) {
          account = {
            'revision': (saved['revision'] as int) + 1,
            'preferences': jsonDecode(
              jsonEncode(saved['preferences']).replaceAll('"$from|', '"$to|'),
            ),
          };
        }
        for (final row in words.values.toList()) {
          if (row['book_id'] != from) continue;
          words.remove(row['identity']);
          row['book_id'] = to;
          row['identity'] = identityOf(row);
          words[row['identity'] as String] = row;
        }
        response.write('null');
      } else if (path.endsWith('/rpc/load_activity')) {
        activityCalls.add(
          jsonDecode(await utf8.decoder.bind(request).join())
              as Map<String, dynamic>,
        );
        response.write(jsonEncode(activity));
      } else if (path.endsWith('/rpc/load_study')) {
        final rows = words.values.toList()
          ..sort(
            (a, b) =>
                (a['added_at'] as String).compareTo(b['added_at'] as String),
          );
        response.write(
          jsonEncode({
            'revision': account?['revision'] ?? 0,
            'preferences': account?['preferences'] ?? <String, dynamic>{},
            'words': [
              for (final row in rows)
                if (row['removed_at'] == null) row,
            ],
            'removedWords': [
              for (final row in rows)
                if (row['removed_at'] != null) row,
            ],
            'progress': progress,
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
        if (upserts.any((row) => refuse.contains(row['word']))) {
          return _fail(response, '54000');
        }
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
        final ids = <String, String>{};
        for (final row in upserts) {
          final identity = identityOf(row);
          final stored = words[identity];
          final version = (stored?['version'] as int? ?? 0) + 1;
          final id = stored?['id'] as String? ?? 'word-${_nextId++}';
          int count(Map<String, dynamic>? from, String field) =>
              from?[field] as int? ?? 0;
          final recalled =
              stored != null &&
              count(row, 'reps') == count(stored, 'reps') + 1 &&
              count(row, 'lapses') == count(stored, 'lapses');
          words[identity] = {
            ...row,
            'id': id,
            'identity': identity,
            'version': version,
            'recalled_at': [
              ...?stored?['recalled_at'] as List?,
              if (recalled)
                row['last_review'] ?? DateTime.now().toUtc().toIso8601String(),
            ],
          };
          versions[identity] = version;
          ids[identity] = id;
        }
        response.write(
          jsonEncode({
            'revision': account?['revision'] ?? 0,
            'versions': versions,
            'ids': ids,
          }),
        );
      }
      await response.close();
    });
    return SupabaseClient('http://127.0.0.1:${server.port}', 'test-key');
  }
}
