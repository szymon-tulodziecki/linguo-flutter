import 'package:flutter/foundation.dart';

import '../data/captured_word.dart';
import '../data/library_book.dart';
import '../utils/word_text.dart';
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
  String? _warnedLanguagePair;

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
    final word = WordText.normalize(token);
    if (!WordText.isValid(word)) return;
    final source = LanguageSettings.sourceFor(book.id, book.language);
    final target = LanguageSettings.target;
    if (source == target) {
      if (_warnedLanguagePair != '$source|$target') {
        _message(
          'Reading and translation languages are the same. Change them using the translation button.',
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
      if (!_disposed) notifyListeners();
      if (saveWord == null) {
        try {
          await TranslationService.translateSaved(captured);
        } catch (_) {
          // Missing translations are shown in the collection, not over the book.
        }
      }
    } catch (_) {
      _message('Could not save the word. Tap it to try again.');
    } finally {
      _pending.remove(captured.identity);
    }
  }
}
