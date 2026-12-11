import 'dart:async';

import 'package:flutter/foundation.dart';

import '../data/captured_word.dart';
import '../data/library_book.dart';
import '../utils/word_text.dart';
import 'study_account.dart';
import 'study_outbox.dart';
import 'translation_queue.dart';
import 'word_service.dart';
import 'reader_highlight.dart';

class WordCapture extends ChangeNotifier {
  WordCapture({
    required this.book,
    required this.onMessage,
    this.saveWord,
    this.removeWord,
    this.loadWords,
  });
  final LibraryBook book;
  final ValueChanged<String> onMessage;
  final Future<void> Function(CapturedWord)? saveWord;
  final Future<void> Function(CapturedWord)? removeWord;
  final Future<List<CapturedWord>> Function()? loadWords;
  final marked = <String>{};
  final _saved = <String>{};
  final _pending = <String>{};
  final _added = <String, CapturedWord>{};
  bool get canUndo => _added.values.any((w) => !_pending.contains(w.identity));
  bool _disposed = false;
  String? _warnedLanguagePair;

  Future<void> load({List<String> chapters = const []}) async {
    if (saveWord != null && loadWords == null) return;
    final words = [
      ...await (loadWords ?? WordService.load)(),
      if (saveWord == null) ...?activeStudy.outbox?.words,
    ];
    if (_disposed) return;
    _saved.addAll(words.map((w) => w.identity));
    for (final word in words.where((w) => w.bookId == book.id)) {
      final occurrence = ReaderHighlight.resolve(word, chapters);
      if (occurrence != null) marked.add(occurrence);
    }
    notifyListeners();
  }

  void _message(String message) {
    if (!_disposed) onMessage(message);
  }

  @override
  void dispose() {
    _disposed = true;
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
      final outbox = activeStudy.outbox;
      if (removeWord != null) {
        await removeWord!(word);
      } else if (saveWord == null && outbox != null && outbox.holds(word)) {
        await outbox.removeWords([word]);
      } else if (saveWord == null) {
        await WordService.remove(word);
      } else {
        throw StateError('Custom capture storage must provide removal.');
      }
      _saved.remove(word.identity);
      _added.remove(occurrence);
      marked.remove(occurrence);
    } catch (_) {
      _message('Could not undo this word. Try again.');
    } finally {
      _pending.remove(word.identity);
      if (!_disposed) notifyListeners();
    }
  }

  Future<void> _queue(CapturedWord captured, String occurrence) async {
    final outbox = saveWord == null ? activeStudy.outbox : null;
    try {
      if (outbox == null) throw StateError('No offline queue.');
      await outbox.addWord(captured);
      _saved.add(captured.identity);
      marked.add(occurrence);
      _added[occurrence] = captured;
    } catch (_) {
      _message('Could not save the word. Triple-tap it to try again.');
    }
  }

  Future<void> capture(String token, String occurrence, String sentence) async {
    final word = WordText.normalize(token);
    if (!WordText.isValid(word)) return;
    final source = studyPreferences.sourceFor(book.id, book.language);
    final target = studyPreferences.targetLanguage;
    if (source == target) {
      if (_warnedLanguagePair != '$source|$target') {
        _message(
          'This book is in your native language. Change it in Reader options → Book language, or your native language in Settings.',
        );
      }
      _warnedLanguagePair = '$source|$target';
      return;
    }
    _warnedLanguagePair = null;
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
    if (_saved.contains(captured.identity) ||
        _pending.contains(captured.identity)) {
      return;
    }
    _pending.add(captured.identity);
    try {
      var added = true;
      if (saveWord != null) {
        await saveWord!(captured);
      } else {
        added = await WordService.add(captured);
      }
      _saved.add(captured.identity);
      if (!added) {
        return;
      }
      marked.add(occurrence);
      _added[occurrence] = captured;
      if (saveWord == null) {
        unawaited(
          _disposed
              ? translationQueue.flush()
              : translationQueue.flushFullBatches(),
        );
      }
    } catch (error) {
      if (refusedForGood(error)) {
        _message('Could not save the word.');
      } else {
        await _queue(captured, occurrence);
      }
    } finally {
      _pending.remove(captured.identity);
      if (!_disposed) notifyListeners();
    }
  }
}
