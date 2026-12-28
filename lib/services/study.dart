import 'dart:async';

import 'package:flutter/foundation.dart';

import '../data/review_algorithm.dart';
import '../utils/plural.dart';
import 'study_account.dart';
import 'study_preferences.dart';
import 'translation_queue.dart';
import 'word_service.dart';

class Study {
  Study(this.account, {TranslationQueue Function(WordService)? translations})
    : words = WordService(account) {
    this.translations = (translations ?? TranslationQueue.new)(words);
    _algorithm = account.preferences.reviewAlgorithm;
    account.preferences.addListener(_rescheduled);
  }

  late ReviewAlgorithm _algorithm;

  void _rescheduled() {
    final algorithm = account.preferences.reviewAlgorithm;
    if (algorithm == _algorithm) return;
    _algorithm = algorithm;
    words.revision.value++;
  }

  static final detached = Study(StudyAccount.inMemory());

  final StudyAccount account;
  final WordService words;
  late final TranslationQueue translations;
  final syncProblem = ValueNotifier<String?>(null);

  StudyPreferences get preferences => account.preferences;

  void translateWaiting() {
    if (account.isSynced) unawaited(syncThenTranslate());
  }

  Future<void> syncThenTranslate() async {
    if (!(account.outbox?.isEmpty ?? true)) {
      try {
        await account.sync();
        syncProblem.value = null;
      } catch (_) {
      } finally {
        syncProblem.value =
            _refusedMessage(account.takeRefusals()) ?? syncProblem.value;
        words.revision.value++;
      }
    }
    await translations.flush();
  }

  static String? _refusedMessage(SyncRefusals refused) {
    final left = [
      if (refused.words > 0) counted(refused.words, 'word'),
      if (refused.positions > 0) counted(refused.positions, 'reading position'),
    ];
    if (left.isEmpty) return null;
    final verb = refused.words + refused.positions == 1 ? 'was' : 'were';
    return '${left.join(' and ')} could not be saved to your account '
        'and $verb left out.';
  }

  void close() {
    account.preferences.removeListener(_rescheduled);
    translations.close();
    account.close();
  }
}
