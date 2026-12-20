import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../data/captured_word.dart';
import '../data/reading_progress.dart';
import '../data/study_word_row.dart';

bool refusedForGood(Object error) =>
    error is PostgrestException &&
    RegExp(r'^(22|23|54)').hasMatch(error.code ?? '');

Future<StudyOutbox?> openOutbox(String userId) async {
  try {
    return await StudyOutbox.open(userId);
  } catch (_) {
    return null;
  }
}

class StudyOutbox extends ChangeNotifier {
  StudyOutbox(this.file);

  static Future<StudyOutbox> open(
    String userId, {
    Future<Directory> Function() directory = getApplicationSupportDirectory,
  }) async {
    final folder = Directory('${(await directory()).path}/outbox');
    final outbox = StudyOutbox(File('${folder.path}/$userId.json'));
    await outbox.load();
    return outbox;
  }

  final File file;
  final _words = <String, CapturedWord>{};
  final _progress = <String, ReadingProgress>{};
  Future<void> _writing = Future.value();

  List<CapturedWord> get words => List.unmodifiable(_words.values);
  List<ReadingProgress> get progress => List.unmodifiable(_progress.values);
  bool get isEmpty => _words.isEmpty && _progress.isEmpty;
  bool holds(CapturedWord word) => _words.containsKey(word.identity);

  Future<void> load() async {
    if (!await file.exists()) return;
    try {
      final saved =
          jsonDecode(await file.readAsString()) as Map<String, dynamic>;
      final words = [
        for (final row in (saved['words'] as List).cast<Map<String, dynamic>>())
          studyWordFromRow(row),
      ];
      final progress = [
        for (final row
            in (saved['progress'] as List).cast<Map<String, dynamic>>())
          ReadingProgress.fromRow(row),
      ];
      for (final word in words) {
        _words[word.identity] = word;
      }
      for (final entry in progress) {
        _progress[entry.bookKey] = entry;
      }
    } catch (_) {
      await file.rename('${file.path}.unreadable');
    }
  }

  Future<void> addWord(CapturedWord word) async {
    if (_words.containsKey(word.identity)) return;
    _words[word.identity] = word;
    try {
      await _save();
    } catch (_) {
      _words.remove(word.identity);
      notifyListeners();
      rethrow;
    }
  }

  Future<void> removeWords(Iterable<CapturedWord> words) {
    for (final word in words) {
      _words.remove(word.identity);
    }
    return _save();
  }

  Future<void> putProgress(ReadingProgress progress) {
    final queued = _progress[progress.bookKey];
    _progress[progress.bookKey] = queued == null
        ? progress
        : progress.alsoReadOn(queued.readDays);
    return _save();
  }

  Future<void> removeProgress(ReadingProgress progress) {
    if (identical(_progress[progress.bookKey], progress)) {
      _progress.remove(progress.bookKey);
    }
    return _save();
  }

  Future<void> _save() {
    notifyListeners();
    final contents = jsonEncode({
      'words': [for (final word in _words.values) word.toRow()],
      'progress': [
        for (final progress in _progress.values) progress.toBookmark(),
      ],
    });
    final write = _writing.then((_) async {
      await file.parent.create(recursive: true);
      final draft = File('${file.path}.tmp');
      await draft.writeAsString(contents, flush: true);
      await draft.rename(file.path);
    });
    _writing = write.then<void>((_) {}, onError: (Object _) {});
    return write;
  }
}
