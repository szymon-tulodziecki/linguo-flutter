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
    return resolveSource(override, metadata);
  }

  static String resolveSource(String selected, String? metadata) {
    if (selected != 'auto') return selected;
    final code = metadata?.trim().toLowerCase().split(RegExp('[-_]')).first;
    const aliases = {
      'eng': 'en',
      'pol': 'pl',
      'deu': 'de',
      'ger': 'de',
      'spa': 'es',
      'fra': 'fr',
      'fre': 'fr',
      'ita': 'it',
      'por': 'pt',
      'ukr': 'uk',
      'jpn': 'ja',
    };
    final normalized = aliases[code] ?? code;
    return languages.containsKey(normalized) ? normalized! : 'en';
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
    String? bookLanguage,
  }) async {
    if ((!languages.containsKey(from) && from != 'auto') ||
        !languages.containsKey(to) ||
        from == to ||
        (from == 'auto' &&
            bookLanguage != null &&
            resolveSource(from, bookLanguage) == to)) {
      throw const FormatException('Choose two different languages.');
    }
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
