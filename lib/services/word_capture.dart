import 'dart:async';

import 'package:flutter/foundation.dart';

import '../data/captured_word.dart';
import '../data/library_book.dart';
import '../data/reader_translation.dart';
import '../utils/word_text.dart';
import 'study.dart';
import 'study_outbox.dart';
import 'reader_highlight.dart';

const captureGatheringTime = Duration(milliseconds: 1500);

class WordCapture extends ChangeNotifier {
  WordCapture({
    required this.study,
    required this.book,
    required this.onMessage,
    this.saveWord,
    this.removeWord,
    this.loadWords,
  }) {
    study.words.revision.addListener(_refreshTranslations);
  }
  final Study study;
  final LibraryBook book;
  final ValueChanged<String> onMessage;
  final Future<void> Function(CapturedWord)? saveWord;
  final Future<void> Function(CapturedWord)? removeWord;
  final Future<List<CapturedWord>> Function()? loadWords;
  final marked = <String>{};
  final _identities = <String, String>{};
  Map<String, CapturedWord> _words = {};
  final _saved = <String>{};
  final _pending = <String>{};
  final _added = <String, CapturedWord>{};
  bool get canUndo => _added.values.any((w) => !_pending.contains(w.identity));
  bool _disposed = false;
  Timer? _gathering;

  String? translationAt(String occurrence, String original) {
    final word = _words[occurrence];
    return word == null ? null : readerTranslation(word, original);
  }

  String? _warnedLanguagePair;

  Future<void> load({List<String> chapters = const []}) async {
    if (saveWord != null && loadWords == null) return;
    final words = [
      ...await (loadWords ?? study.words.load)(),
      if (saveWord == null) ...?study.account.outbox?.words,
    ];
    if (_disposed) return;
    _saved.addAll(words.map((w) => w.identity));
    final target = study.preferences.targetLanguage;
    final captured = words.where((w) => w.bookId == book.id);
    for (final word in [
      ...captured.where((w) => w.targetLanguage != target),
      ...captured.where((w) => w.targetLanguage == target),
    ]) {
      final occurrence = ReaderHighlight.resolve(word, chapters);
      if (occurrence != null) _mark(occurrence, word);
    }
    _words = _wordsShown(words);
    notifyListeners();
  }

  void _mark(String occurrence, CapturedWord word) {
    marked.add(occurrence);
    _identities[occurrence] = word.identity;
  }

  Map<String, CapturedWord> _wordsShown(List<CapturedWord> words) {
    final byIdentity = {for (final word in words) word.identity: word};
    return {
      for (final MapEntry(key: occurrence, value: identity)
          in _identities.entries)
        occurrence: ?byIdentity[identity],
    };
  }

  Future<void> _refreshTranslations() async {
    if (saveWord != null && loadWords == null) return;
    final List<CapturedWord> words;
    try {
      words = await (loadWords ?? study.words.load)();
    } catch (_) {
      return;
    }
    if (_disposed) return;
    final shown = _wordsShown(words);
    if (mapEquals(shown, _words)) return;
    _words = shown;
    notifyListeners();
  }

  void _message(String message) {
    if (!_disposed) onMessage(message);
  }

  @override
  void dispose() {
    _disposed = true;
    _gathering?.cancel();
    study.words.revision.removeListener(_refreshTranslations);
    super.dispose();
  }

  Future<void> toggle(String token, String occurrence, String sentence) =>
      _added.containsKey(occurrence)
      ? undo(occurrence)
      : capture(token, occurrence, sentence);

  Future<void> undoLast() async {
    final available = _added.entries.where(
      (e) => !_pending.contains(e.value.identity),
    );
    if (available.isNotEmpty) await undo(available.last.key);
  }

  Future<void> undo(String occurrence) async {
    final word = _added[occurrence];
    if (word == null || _pending.contains(word.identity)) return;
    _pending.add(word.identity);
    try {
      final outbox = study.account.outbox;
      if (removeWord != null) {
        await removeWord!(word);
      } else if (saveWord == null && outbox != null && outbox.holds(word)) {
        await outbox.removeWords([word]);
      } else if (saveWord == null) {
        await study.words.undoCapture(word);
      } else {
        throw StateError('Custom capture storage must provide removal.');
      }
      _saved.remove(word.identity);
      _added.remove(occurrence);
      marked.remove(occurrence);
      _identities.remove(occurrence);
      _words = {..._words}..remove(occurrence);
    } catch (_) {
      _message('Could not undo this word. Try again.');
    } finally {
      _pending.remove(word.identity);
      if (!_disposed) notifyListeners();
    }
  }

  Future<void> _queue(CapturedWord captured, String occurrence) async {
    final outbox = saveWord == null ? study.account.outbox : null;
    try {
      if (outbox == null) throw StateError('No offline queue.');
      await outbox.addWord(captured);
      _saved.add(captured.identity);
      _mark(occurrence, captured);
      _added[occurrence] = captured;
    } catch (_) {
      _message('Could not save the word. Triple-tap it to try again.');
    }
  }

  bool _sameLanguage(String source, String target) {
    final pair = '$source|$target';
    if (source != target) {
      _warnedLanguagePair = null;
      return false;
    }
    if (_warnedLanguagePair != pair) {
      _message(
        'This book is in your native language. Change it in Reader options → Book language, or your native language in Settings.',
      );
    }
    _warnedLanguagePair = pair;
    return true;
  }

  Future<bool> _store(CapturedWord captured) async {
    final save = saveWord;
    if (save == null) return study.words.add(captured);
    await save(captured);
    return true;
  }

  void _translateSoon() {
    if (saveWord != null) return;
    _gathering?.cancel();
    if (_disposed) {
      unawaited(study.translations.flush());
      return;
    }
    _gathering = Timer(
      captureGatheringTime,
      () => unawaited(study.translations.flush()),
    );
  }

  Future<void> capture(String token, String occurrence, String sentence) async {
    final word = WordText.normalize(token);
    if (!WordText.isValid(word)) return;
    final source = study.preferences.sourceFor(book.id, book.language);
    final target = study.preferences.targetLanguage;
    if (_sameLanguage(source, target)) return;
    final now = DateTime.now();
    final captured = CapturedWord(
      word: word,
      sentence: sentence,
      addedAt: now,
      due: now,
      bookId: book.id,
      bookTitle: book.title,
      readerOccurrence: occurrence,
      sourceLanguage: source,
      targetLanguage: target,
    );
    final identity = captured.identity;
    if (_saved.contains(identity) || _pending.contains(identity)) return;
    _pending.add(identity);
    try {
      final added = await _store(captured);
      _saved.add(identity);
      if (!added) return;
      _mark(occurrence, captured);
      _added[occurrence] = captured;
      _translateSoon();
      unawaited(_refreshTranslations());
    } catch (error) {
      if (refusedForGood(error)) {
        _message('Could not save the word.');
      } else {
        await _queue(captured, occurrence);
      }
    } finally {
      _pending.remove(identity);
      if (!_disposed) notifyListeners();
    }
  }
}
