import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../data/captured_word.dart';
import '../data/reading_progress.dart';
import '../data/review_algorithm.dart';
import '../data/review_mode.dart';
import '../data/study_activity.dart';
import '../data/study_word_row.dart';
import '../data/vocabulary.dart';
import '../data/word_collection.dart';
import '../utils/day.dart';
import 'study_outbox.dart';
import 'study_preferences.dart';
import 'word_store.dart';

part 'study_account_activity.dart';
part 'study_account_sync.dart';
part 'study_account_rows.dart';

typedef StudyEdit<T> = Future<T> Function(
  WordStore words,
  StudyPreferences preferences,
);

class StudyAccount {
  StudyAccount.inMemory() : client = null, userId = null, outbox = null;
  StudyAccount(this.client, this.userId, {this.outbox});
  final SupabaseClient? client;
  final String? userId;
  final StudyOutbox? outbox;
  bool _loaded = false;
  int _revision = 0;
  bool get isNew => _revision == 0 && _words.isEmpty;
  List<CapturedWord> _words = [];
  List<CapturedWord> get words => List.unmodifiable(_words);
  Map<String, String> _wordIds = {};
  Map<String, int> _versions = {};
  Map<String, String> _bookKeys = {};
  Map<String, dynamic> _options = {};
  Map<String, ReadingProgress> _progress = {};
  Future<void> _pending = Future.value();

  bool get isSynced => client != null;

  ReadingProgress? progressFor(String bookKey) => _progress[bookKey];

  late final preferences = StudyPreferences(
    save: (apply) => edit((_, draft) async => apply(draft)),
  );

  bool _closed = false;

  void close() => _closed = true;

  void _ensureOpen() {
    if (_closed) throw StateError('This study session has ended.');
  }

  Future<void> load() async {
    _ensureOpen();
    final database = client;
    if (database == null) return;
    final study = await database.rpc<Map<String, dynamic>>('load_study');
    final wordRows = (study['words'] as List).cast<Map<String, dynamic>>();
    _revision = study['revision'] as int;
    final algorithm = reviewAlgorithmNamed(
      (study['preferences'] as Map)['reviewAlgorithm'],
    );
    _words = [
      for (final wordRow in wordRows)
        studyWordFromRow(wordRow).scheduledBy(algorithm),
    ];
    _wordIds = {};
    _versions = {};
    for (final wordRow in wordRows) {
      _remember(
        wordRow['identity'] as String,
        wordRow['id'] as String,
        wordRow['version'] as int,
      );
    }
    _options = study['preferences'] as Map<String, dynamic>;
    final progressRows = (study['progress'] as List? ?? [])
        .cast<Map<String, dynamic>>();
    _bookKeys = {
      for (final progressRow in progressRows)
        progressRow['book_id'] as String: progressRow['book_key'] as String,
    };
    _progress = {
      for (final progressRow in progressRows)
        progressRow['book_key'] as String: ReadingProgress.fromRow(progressRow),
    };
    preferences.restore(_options);
    _loaded = true;
  }

  Future<void> saveProgress(ReadingProgress progress) async {
    _ensureOpen();
    final box = outbox;
    try {
      await _upsertProgress(progress);
    } catch (_) {
      if (box == null) rethrow;
      await box.putProgress(progress);
    }
    _progress[progress.bookKey] = progress;
  }

  Future<void> _upsertProgress(ReadingProgress progress) async {
    final database = client;
    if (database == null) return;
    final book = await database.rpc<String>(
      'save_reading_progress',
      params: {'bookmark': progress.toBookmark()},
    );
    _bookKeys[book] = progress.bookKey;
  }

  Future<int>? _syncing;

  Future<int> sync() =>
      _syncing ??= _sync().whenComplete(() => _syncing = null);

  Future<void> _addAll(List<CapturedWord> words) => edit((store, _) async {
    for (final word in words) {
      await store.add(word);
    }
  });

  Future<int> _sync() async {
    final box = outbox;
    if (_closed || client == null || box == null || box.isEmpty) return 0;
    if (!_loaded) await load();
    final refused = await _syncWords(box);
    await _syncProgress(box);
    return refused;
  }

  Future<void> renameBook(String from, String to) async {
    await edit((store, settings) async {
      await store.renameBook(from, to);
      await settings.renameBook(from, to);
    });
    final progress = _progress[from];
    if (progress != null && !_progress.containsKey(to)) {
      await saveProgress(
        ReadingProgress(
          bookKey: to,
          chapter: progress.chapter,
          chapterOffset: progress.chapterOffset,
          fraction: progress.fraction,
          chapterCount: progress.chapterCount,
          openedAt: progress.openedAt,
        ),
      );
    }
  }

  bool isNews(String table, Map<String, dynamic> row) => switch (table) {
    'profiles' => row['revision'] != _revision,
    'words' => _versions[row['id']] != row['version'],
    'reading_progress' => _isNewProgress(row),
    _ => false,
  };

  Future<void> refresh() {
    final result = _pending.then((_) => load());
    _pending = result.then<void>((_) {}, onError: (Object _, StackTrace _) {});
    return result;
  }

  Future<void> _save(
    VocabularyChanges changes,
    Map<String, dynamic>? preferences,
    ReviewMode? reviewMode,
  ) async {
    final database = client;
    if (database == null) return;
    try {
      final saved = await database.rpc<Map<String, dynamic>>(
        'save_study_edit',
        params: {
          'expected_revision': _revision,
          'new_preferences': preferences,
          'upserts': [
            for (final word in changes.upserts)
              {
                ...word.toRow(),
                'version': _versions[_wordIds[word.identity]],
                'review_mode': ?reviewMode?.name,
              },
          ],
          'deletes': changes.deletes,
        },
      );
      _revision = saved['revision'] as int;
      changes.deletes.forEach(_forget);
      final ids = (saved['ids'] as Map).cast<String, String>();
      (saved['versions'] as Map).cast<String, int>().forEach(
        (identity, version) => _remember(identity, ids[identity]!, version),
      );
    } catch (_) {
      await load();
      rethrow;
    }
  }

  Future<T> edit<T>(StudyEdit<T> operation, {ReviewMode? reviewMode}) {
    final result = _pending.then((_) async {
      _ensureOpen();
      if (client != null && !_loaded) {
        throw StateError('Connect to load your study data before editing.');
      }
      final store = WordStore(_words);
      final settings = StudyPreferences()..restore(_options);
      final before = jsonEncode(settings.toJson());
      try {
        final value = await operation(store, settings);
        final next = await store.load();
        final options = settings.toJson();
        final optionsChanged = jsonEncode(options) != before;
        final changes = VocabularyChanges.between(_words, next);
        if (optionsChanged || !changes.isEmpty) {
          await _save(changes, optionsChanged ? options : null, reviewMode);
        }
        _words = [
          for (final word in next) word.scheduledBy(settings.reviewAlgorithm),
        ];
        _options = options;
        preferences.restore(options);
        return value;
      } finally {
        settings.dispose();
      }
    });
    _pending = result.then<void>((_) {}, onError: (Object _, StackTrace _) {});
    return result;
  }
}
