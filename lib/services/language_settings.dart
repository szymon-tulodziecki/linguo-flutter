import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

const languages = <String, String>{
  'en': 'English',
  'pl': 'Polski',
  'de': 'Deutsch',
  'es': 'Español',
  'fr': 'Français',
  'it': 'Italiano',
  'pt': 'Português',
  'uk': 'Українська',
  'ja': '日本語',
};

String languageLabel(String code) => languages[code] ?? code.toUpperCase();

class LanguageSettings {
  static final revision = ValueNotifier(0);
  static String source = 'auto';
  static String target = 'pl';
  static final Map<String, String> _bookSources = {};

  static String sourceFor(String? bookId, String? metadata) {
    final override = _bookSources[bookId] ?? source;
    if (override != 'auto') return override;
    final code = metadata?.toLowerCase().split(RegExp('[-_]')).first;
    return languages.containsKey(code) ? code! : 'en';
  }

  static String selectionFor(String? bookId) => _bookSources[bookId] ?? source;

  static Future<File> _file() async => File(
    '${(await getApplicationDocumentsDirectory()).path}/language-settings.json',
  );

  static Future<void> load() async {
    try {
      final file = await _file();
      if (!await file.exists()) return;
      final json =
          jsonDecode(await file.readAsString()) as Map<String, dynamic>;
      final from = json['source'];
      final to = json['target'];
      if (from == 'auto' || languages.containsKey(from)) {
        source = from as String;
      }
      if (languages.containsKey(to)) target = to as String;
      final overrides = json['books'] as Map<String, dynamic>? ?? {};
      _bookSources.clear();
      for (final entry in overrides.entries) {
        if (entry.value == 'auto' || languages.containsKey(entry.value)) {
          _bookSources[entry.key] = entry.value as String;
        }
      }
      revision.value++;
    } on FileSystemException {
      return;
    } on FormatException {
      return;
    }
  }

  static Future<void> save({
    required String from,
    required String to,
    String? bookId,
  }) async {
    final nextBooks = {..._bookSources};
    if (bookId != null) nextBooks[bookId] = from;
    final file = await _file();
    await file.parent.create(recursive: true);
    await file.writeAsString(
      jsonEncode({
        'source': bookId == null ? from : source,
        'target': to,
        'books': nextBooks,
      }),
      flush: true,
    );
    if (bookId == null) source = from;
    target = to;
    _bookSources
      ..clear()
      ..addAll(nextBooks);
    revision.value++;
  }
}
