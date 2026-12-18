import 'package:linguo/services/context_translation.dart';
import 'package:linguo/services/study_account.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'support.dart';

typedef RecordTiming = void Function(
  String metric,
  Map<String, Object?> values,
);

Future<void> measureNetwork(RecordTiming record) async {
  const url = String.fromEnvironment('BENCHMARK_SUPABASE_URL');
  const key = String.fromEnvironment('BENCHMARK_SUPABASE_PUBLISHABLE_KEY');
  if (url.isEmpty || key.isEmpty) {
    for (final metric in ['save_word', 'translation_round_trip', 'sync']) {
      record(metric, {
        'status': 'skipped',
        'reason': 'benchmark project not configured',
      });
    }
    return;
  }
  final client = SupabaseClient(url, key);
  StudyAccount? account;
  try {
    final auth = await client.auth.signInAnonymously();
    account = StudyAccount(client, auth.user!.id);
    await account.load();
    for (var sample = 0; sample < 5; sample++) {
      final word = sampleWords.first.copyWith(bookId: 'benchmark-$sample');
      Future<void> measure(
        String metric,
        Future<void> Function() action,
      ) async {
        final clock = Stopwatch()..start();
        try {
          await action();
          clock.stop();
          record(metric, {
            'status': 'ok',
            'sample': sample,
            'elapsed_us': clock.elapsedMicroseconds,
          });
        } catch (error) {
          clock.stop();
          record(metric, {
            'status': 'error',
            'sample': sample,
            'elapsed_us': clock.elapsedMicroseconds,
            'error_type': error.runtimeType.toString(),
          });
          rethrow;
        }
      }

      await measure(
        'save_word',
        () => account!.edit((store, _) => store.add(word)),
      );
      await measure('sync', account.refresh);
      await measure('translation_round_trip', () async {
        final cards = await translateInContext(client, [word]);
        if (cards[word.captureKey] == null) {
          throw StateError('Missing translation');
        }
      });
    }
  } finally {
    account?.close();
    try {
      if (client.auth.currentUser != null) {
        final clock = Stopwatch()..start();
        try {
          await client.rpc<void>('delete_anonymous_account');
          clock.stop();
          record('cleanup', {
            'status': 'ok',
            'elapsed_us': clock.elapsedMicroseconds,
          });
        } catch (error) {
          clock.stop();
          record('cleanup', {
            'status': 'error',
            'elapsed_us': clock.elapsedMicroseconds,
            'error_type': error.runtimeType.toString(),
            'user_id': client.auth.currentUser!.id,
          });
          rethrow;
        }
      }
    } finally {
      await client.dispose();
    }
  }
}
