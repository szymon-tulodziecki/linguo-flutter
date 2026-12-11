import 'dart:async';

import 'package:flutter/foundation.dart';

import '../data/captured_word.dart';
import '../data/context_card.dart';
import '../utils/plural.dart';
import 'context_translation.dart';
import 'study_account.dart';
import 'translated_study_set.dart' show Translate;
import 'translation_service.dart';
import 'word_service.dart';

typedef TranslateInContext = Future<Map<String, ContextCard>> Function(
  List<CapturedWord> batch,
);

const _retryDelay = Duration(minutes: 10);
const _suggestionTimeout = Duration(seconds: 20);
const _maxFailedBatches = 2;

class TranslationQueue {
  TranslationQueue({
    TranslateInContext? inContext,
    this.translateWord = TranslationService.translate,
    this.now = DateTime.now,
  }) : inContext =
           inContext ??
           ((batch) => translateInContext(activeStudy.client, batch));

  final TranslateInContext inContext;
  final Translate translateWord;
  final DateTime Function() now;

  StudyAccount? _account;
  final _postponed = <String, DateTime>{};
  final _askedAlone = <String>{};
  DateTime? _pausedUntil;
  Future<void>? _running;
  bool _runAgain = false;

  bool get _paused => _pausedUntil?.isAfter(now()) ?? false;

  Set<String> get _waitingLater => {
    for (final MapEntry(:key, :value) in _postponed.entries)
      if (value.isAfter(now())) key,
  };

  void _postpone(Iterable<CapturedWord> words) {
    final until = now().add(_retryDelay);
    for (final word in words) {
      _postponed[word.captureKey] = until;
    }
  }

  Future<void> flushFullBatches() async {
    _follow(activeStudy);
    final waiting = activeStudy.words.where(
      (word) =>
          word.needsTranslation && !_waitingLater.contains(word.captureKey),
    );
    if (waiting.length >= contextBatchSize) await flush();
  }

  Future<void> flush() {
    final running = _running;
    if (running != null) {
      _runAgain = true;
      return running;
    }
    return _running = _drain();
  }

  Future<void> retry() {
    _postponed.clear();
    _askedAlone.clear();
    return flush();
  }

  Future<CapturedWord> suggest(CapturedWord word) async {
    if (!_paused) {
      try {
        final card = (await inContext([word])
            .timeout(_suggestionTimeout))[word.captureKey];
        if (card != null) return _usable(word, card).applyTo(word);
      } on ContextQuotaUsed catch (quota) {
        _pausedUntil = quota.retryAt;
      } catch (_) {}
    }
    return word.copyWith(
      translation: await translateWord(
        word.word,
        word.sourceLanguage,
        word.targetLanguage,
      ),
      translationSource: TranslationSource.word,
      studySentence: () => null,
      sentenceTranslation: () => null,
    );
  }

  void _follow(StudyAccount account) {
    if (identical(account, _account)) return;
    _account = account;
    _postponed.clear();
    _askedAlone.clear();
  }

  Future<void> _drain() async {
    try {
      do {
        _runAgain = false;
        await _run();
      } while (_runAgain);
    } finally {
      _running = null;
    }
  }

  Future<void> _run() async {
    final account = activeStudy;
    _follow(account);
    try {
      await _translateInContext(account);
      await _translateAlone(account);
    } catch (_) {}
  }

  Future<void> _translateInContext(StudyAccount account) async {
    var failed = 0;
    while (!_paused &&
        failed < _maxFailedBatches &&
        identical(account, activeStudy)) {
      final batch = nextContextBatch(account.words, skip: _waitingLater);
      if (batch.isEmpty) return;
      final Map<String, ContextCard> cards;
      try {
        cards = await inContext(batch);
      } on ContextQuotaUsed catch (quota) {
        _pausedUntil = quota.retryAt;
        return;
      } on ContextFailed {
        _postpone(batch);
        failed++;
        continue;
      } catch (_) {
        return;
      }
      if (!identical(account, activeStudy)) return;
      final usable = <String, ContextCard>{};
      for (final word in batch) {
        final card = cards[word.captureKey];
        if (card == null) continue;
        try {
          usable[word.captureKey] = _usable(word, card);
        } on MissingTranslation {
          continue;
        }
      }
      await WordService.edit((store, _) => store.applyContextCards(usable));
      _postpone(batch);
    }
  }

  ContextCard _usable(CapturedWord word, ContextCard card) =>
      card.withTranslation(
        TranslationService.usableTranslation(word.word, card.translation),
      );

  Future<void> _translateAlone(StudyAccount account) async {
    final waiting = account.words.where(
      (word) => word.needsTranslation && !_askedAlone.contains(word.captureKey),
    );
    for (final word in waiting.toList()) {
      if (!identical(account, activeStudy)) return;
      try {
        final translation = await translateWord(
          word.word,
          word.sourceLanguage,
          word.targetLanguage,
        );
        if (!identical(account, activeStudy)) return;
        await WordService.edit(
          (store, _) => store.applyWordTranslation(word, translation),
        );
      } on MissingTranslation {
        _askedAlone.add(word.captureKey);
      }
    }
  }
}

final translationQueue = TranslationQueue();

void translateWaitingWords() {
  if (activeStudy.isSynced) unawaited(syncThenTranslate());
}

final syncProblem = ValueNotifier<String?>(null);

Future<void> syncThenTranslate({TranslationQueue? queue}) async {
  final account = activeStudy;
  if (!(account.outbox?.isEmpty ?? true)) {
    try {
      final refused = await account.sync();
      syncProblem.value = refused == 0
          ? null
          : '${counted(refused, 'word')} could not be saved to your account '
                'and ${refused == 1 ? 'was' : 'were'} left out.';
    } catch (_) {
    } finally {
      WordService.revision.value++;
    }
  }
  await (queue ?? translationQueue).flush();
}
