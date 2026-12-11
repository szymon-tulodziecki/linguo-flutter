import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

import '../data/captured_word.dart';
import '../data/reading_progress.dart';
import '../data/study_word_row.dart';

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
    final Map<String, dynamic> saved;
    try {
      saved = jsonDecode(await file.readAsString()) as Map<String, dynamic>;
    } on FormatException {
      return;
    }
    for (final row in (saved['words'] as List).cast<Map<String, dynamic>>()) {
      final word = studyWordFromRow(row);
      _words[word.identity] = word;
    }
    for (final row
        in (saved['progress'] as List).cast<Map<String, dynamic>>()) {
      final progress = ReadingProgress.fromRow(row);
      _progress[progress.bookKey] = progress;
    }
  }

  Future<void> addWord(CapturedWord word) {
    _words.putIfAbsent(word.identity, () => word);
    return _save();
  }

  Future<void> removeWords(Iterable<CapturedWord> words) {
    for (final word in words) {
      _words.remove(word.identity);
    }
    return _save();
  }

  Future<void> putProgress(ReadingProgress progress) {
    _progress[progress.bookKey] = progress;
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
      'progress': [for (final progress in _progress.values) progress.toRow()],
    });
    return _writing = _writing.then((_) async {
      await file.parent.create(recursive: true);
      final draft = File('${file.path}.tmp');
      await draft.writeAsString(contents, flush: true);
      await draft.rename(file.path);
    });
  }
}
