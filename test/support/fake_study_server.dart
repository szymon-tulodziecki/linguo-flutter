import 'dart:convert';
import 'dart:io';

import 'package:supabase_flutter/supabase_flutter.dart';

class FakeStudyServer {
  Map<String, dynamic>? account;
  final words = <String, Map<String, dynamic>>{};
  final calls = <Map<String, dynamic>>[];
  final progress = <Object?>[];
  bool offline = false;
  final refuse = <String>{};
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
      if (offline) {
        response.statusCode = 503;
      } else if (path.endsWith('/reading_progress')) {
        if (request.method == 'POST') {
          progress.add(jsonDecode(await utf8.decoder.bind(request).join()));
        }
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
