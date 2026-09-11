import 'package:flutter/foundation.dart';

import '../data/captured_word.dart';
import '../data/library_book.dart';
import 'language_settings.dart';
import 'translation_service.dart';
import 'word_service.dart';

class WordCapture extends ChangeNotifier {
  WordCapture({required this.book, required this.onMessage, this.saveWord});
  final LibraryBook book;
  final ValueChanged<String> onMessage;
  final Future<void> Function(CapturedWord)? saveWord;
  final marked = <String>{};
  final _saved = <String>{};
  final _pending = <String>{};
  bool _disposed = false;

  Future<void> load() async {
    if (saveWord != null) return;
    final words = await WordService.load();
    _saved.addAll(words.map((w) => w.identity));
  }

  void _message(String message) {
    if (!_disposed) onMessage(message);
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  Future<void> capture(String token, String occurrence, String sentence) async {
    final word = token.replaceAll(
      RegExp(r'^[^\p{L}\p{N}]+|[^\p{L}\p{N}]+$', unicode: true),
      '',
    );
    if (word.isEmpty) return;
    final now = DateTime.now();
    final captured = CapturedWord(
      word: word,
      sentence: sentence,
      addedAt: now,
      due: now,
      bookId: book.id,
      bookTitle: book.title,
      sourceLanguage: LanguageSettings.sourceFor(book.id, book.language),
      targetLanguage: LanguageSettings.target,
    );
    if (_saved.contains(captured.identity) ||
        _pending.contains(captured.identity)) {
      _message('Already in this book’s set');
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
        _message('Already in this book’s set');
        return;
      }
      marked.add(occurrence);
      if (!_disposed) notifyListeners();
      _message('Saved “$word”');
      if (saveWord == null) {
        try {
          final translation = await TranslationService.translateSaved(captured);
          _message('$word → $translation');
        } catch (_) {
          _message('Word saved. Add or retry its translation in Sets.');
        }
      }
    } catch (_) {
      _message('Could not save the word. Tap it to try again.');
    } finally {
      _pending.remove(captured.identity);
    }
  }
}
