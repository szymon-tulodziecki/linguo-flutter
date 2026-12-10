import 'package:supabase_flutter/supabase_flutter.dart';

import '../data/captured_word.dart';
import '../data/context_card.dart';

class ContextQuotaUsed implements Exception {
  const ContextQuotaUsed(this.retryAt);
  final DateTime retryAt;
}

class ContextUnavailable implements Exception {
  const ContextUnavailable();
}

class ContextFailed implements Exception {
  const ContextFailed();
}

Future<Map<String, ContextCard>> translateInContext(
  SupabaseClient? client,
  List<CapturedWord> batch,
) async {
  if (client == null) throw const ContextUnavailable();
  try {
    final response = await client.functions
        .invoke(
          'translate-words',
          body: {
            'source': batch.first.sourceLanguage,
            'target': batch.first.targetLanguage,
            'words': [for (final word in batch) word.toContextRequest()],
          },
        )
        .timeout(const Duration(seconds: 90));
    final cards = ((response.data as Map)['cards'] as List)
        .cast<Map<String, dynamic>>();
    return {
      for (final card in cards)
        batch[card['id'] as int].captureKey: ContextCard.fromJson(card),
    };
  } on FunctionException catch (error) {
    if (error.details case {
      'code': 'quota_used',
      'retryAt': final String retryAt,
    }) {
      throw ContextQuotaUsed(DateTime.parse(retryAt));
    }
    if (error.status >= 500) throw const ContextFailed();
    rethrow;
  }
}
