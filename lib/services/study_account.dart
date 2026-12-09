import 'package:supabase_flutter/supabase_flutter.dart';

import '../data/captured_word.dart';
import '../data/reading_progress.dart';
import 'study_preferences.dart';
import 'word_store.dart';

typedef StudyEdit<T> = Future<T> Function(
  WordStore words,
  StudyPreferences preferences,
);

/// Each session owns its queue, snapshot and authenticated row.
class StudyAccount {
  StudyAccount.inMemory() : client = null, userId = null;
  StudyAccount(this.client, this.userId);
  final SupabaseClient? client;
  final String? userId;
  bool _loaded = false;
  int _revision = 0;
  bool get isNew => _revision == 0;
  List<CapturedWord> _words = [];
  List<CapturedWord> get words => List.unmodifiable(_words);
  Map<String, dynamic> _options = {};
  Map<String, ReadingProgress> _progress = {};
  Future<void> _pending = Future.value();

  bool get isSynced => client != null;

  ReadingProgress? progressFor(String bookKey) => _progress[bookKey];

  late final preferences = StudyPreferences(
    save: (apply) => edit((_, draft) async => apply(draft)),
  );

  Future<void> load() async {
    final database = client;
    if (database == null) return;
    final row = await database
        .from('study_accounts')
        .select()
        .eq('user_id', userId!)
        .maybeSingle();
    _revision = row?['revision'] as int? ?? 0;
    _words = [
      for (final entry in row?['words'] as List? ?? [])
        CapturedWord.fromJson(entry as Map<String, dynamic>),
    ];
    _options = row?['preferences'] as Map<String, dynamic>? ?? {};
    final progressRows = await database
        .from('reading_progress')
        .select()
        .eq('user_id', userId!);
    _progress = {
      for (final progressRow in progressRows)
        progressRow['book_key'] as String: ReadingProgress.fromRow(progressRow),
    };
    preferences.restore(_options);
    _loaded = true;
  }

  Future<void> saveProgress(ReadingProgress progress) async {
    final database = client;
    if (database != null) {
      await database.from('reading_progress').upsert({
        'user_id': userId,
        ...progress.toRow(),
      });
    }
    _progress[progress.bookKey] = progress;
  }

  /// Moves words, sets and reading progress filed under [from] to [to].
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

  Future<T> edit<T>(StudyEdit<T> operation) {
    final result = _pending.then((_) async {
      if (client != null && !_loaded) {
        throw StateError('Connect to load your study data before editing.');
      }
      final store = WordStore(_words);
      final settings = StudyPreferences()..restore(_options);
      try {
        final value = await operation(store, settings);
        final next = await store.load();
        final options = settings.toJson();
        final database = client;
        if (database != null) {
          final data = {
            'user_id': userId,
            'revision': _revision + 1,
            'words': next.map((word) => word.toJson()).toList(),
            'preferences': options,
          };
          try {
            if (_revision == 0) {
              await database.from('study_accounts').insert(data);
            } else {
              final updated = await database
                  .from('study_accounts')
                  .update(data)
                  .eq('user_id', userId!)
                  .eq('revision', _revision)
                  .select('revision');
              if (updated.isEmpty) {
                throw StateError('Study data changed. Try again.');
              }
            }
          } catch (_) {
            await load();
            rethrow;
          }
        }
        _revision++;
        _words = next;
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

StudyAccount activeStudy = StudyAccount.inMemory();

StudyPreferences get studyPreferences => activeStudy.preferences;
