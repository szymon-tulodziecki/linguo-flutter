import 'package:supabase_flutter/supabase_flutter.dart';

import '../data/captured_word.dart';
import 'study_preferences.dart';
import 'word_store.dart';

typedef StudyEdit<T> = Future<T> Function(
  WordStore words,
  StudyPreferences preferences,
);

/// Each session owns its queue, snapshot and authenticated row.
class StudyAccount {
  StudyAccount.guest() : client = null, userId = null;
  StudyAccount(this.client, this.userId);
  final SupabaseClient? client;
  final String? userId;
  bool _loaded = false;
  int _revision = 0;
  bool get isNew => _revision == 0;
  List<CapturedWord> _words = [];
  List<CapturedWord> get words => List.unmodifiable(_words);
  Map<String, dynamic> _options = {};
  Future<void> _pending = Future.value();

  late final preferences = StudyPreferences(account: this);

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
    preferences.restore(_options);
    _loaded = true;
  }

  Future<T> edit<T>(StudyEdit<T> operation) {
    final result = _pending.then((_) async {
      if (client != null && !_loaded) {
        throw StateError('Connect to load your study data before editing.');
      }
      final store = WordStore.draft(_words);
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
                  .select('revision')
                  .maybeSingle();
              if (updated == null) {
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

StudyAccount activeStudy = StudyAccount.guest();
