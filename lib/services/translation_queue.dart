import 'dart:async';

import '../data/captured_word.dart';
import '../data/context_card.dart';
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
  TranslationQueue(
    this.words, {
    TranslateInContext? inContext,
    this.translateWord = TranslationService.translate,
    this.now = DateTime.now,
  }) : inContext =
           inContext ??
           ((batch) => translateInContext(words.account.client, batch));

  final WordService words;
  StudyAccount get account => words.account;
  bool _closed = false;

  final TranslateInContext inContext;
  final Translate translateWord;
  final DateTime Function() now;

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
    final waiting = account.words.where(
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

  void close() => _closed = true;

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
    if (_closed) return;
    try {
      await _translateInContext();
      await _translateAlone();
    } catch (_) {}
  }

  Future<void> _translateInContext() async {
    var failed = 0;
    while (!_paused && failed < _maxFailedBatches && !_closed) {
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
      if (_closed) return;
      final usable = _usableCards(batch, cards);
      await words.edit((store, _) => store.applyContextCards(usable));
      _postpone(batch);
    }
  }

  Map<String, ContextCard> _usableCards(
    List<CapturedWord> batch,
    Map<String, ContextCard> cards,
  ) {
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
    return usable;
  }

  ContextCard _usable(CapturedWord word, ContextCard card) =>
      card.withTranslation(
        TranslationService.usableTranslation(word.word, card.translation),
      );

  Future<void> _translateAlone() async {
    final waiting = account.words.where(
      (word) => word.needsTranslation && !_askedAlone.contains(word.captureKey),
    );
    for (final word in waiting.toList()) {
      if (_closed) return;
      try {
        final translation = await translateWord(
          word.word,
          word.sourceLanguage,
          word.targetLanguage,
        );
        if (_closed) return;
        await words.edit(
          (store, _) => store.applyWordTranslation(word, translation),
        );
      } on MissingTranslation {
        _askedAlone.add(word.captureKey);
      }
    }
  }
}
