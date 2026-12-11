import 'dart:async';

import 'package:flutter/foundation.dart';

import '../utils/plural.dart';
import 'study_account.dart';
import 'study_preferences.dart';
import 'translation_queue.dart';
import 'word_service.dart';

class Study {
  Study(this.account, {TranslationQueue Function(WordService)? translations})
    : words = WordService(account) {
    this.translations = (translations ?? TranslationQueue.new)(words);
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
        final refused = await account.sync();
        syncProblem.value = refused == 0 ? null : _refusedMessage(refused);
      } catch (_) {
      } finally {
        words.revision.value++;
      }
    }
    await translations.flush();
  }

  static String _refusedMessage(int refused) {
    final verb = refused == 1 ? 'was' : 'were';
    return '${counted(refused, 'word')} could not be saved to your account '
        'and $verb left out.';
  }

  void close() {
    translations.close();
    account.close();
  }
}
