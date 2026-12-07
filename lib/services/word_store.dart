import '../data/captured_word.dart';
import '../utils/word_text.dart';

/// The words of one account edit. Serialises changes so simultaneous
/// captures never overwrite each other.
class WordStore {
  WordStore(List<CapturedWord> words) : _words = [...words];
  List<CapturedWord> _words;
  Future<void> _pending = Future.value();

  Future<T> _exclusive<T>(Future<T> Function() operation) {
    final result = _pending.then((_) => operation());
    _pending = result.then<void>((_) {}, onError: (Object _, StackTrace _) {});
    return result;
  }

  Future<List<CapturedWord>> load() async => [..._words];

  Future<void> _save(List<CapturedWord> words) async => _words = words;

  Future<bool> add(CapturedWord word) => _exclusive(() async {
    if (!WordText.isValid(word.word)) {
      throw const FormatException('Select a single word.');
    }
    final words = await load();
    if (words.any((w) => w.identity == word.identity)) return false;
    words.add(word);
    await _save(words);
    return true;
  });

  Future<List<CapturedWord>> saveTranslations(
    List<CapturedWord> translations,
  ) => _exclusive(() async {
    final words = {for (final word in await load()) word.identity: word};
    for (final translation in translations) {
      final existing = words[translation.identity];
      if (existing == null) {
        words[translation.identity] = translation;
      } else if (!existing.hasTranslation) {
        words[translation.identity] = existing.copyWith(
          translation: translation.translation,
        );
      }
    }
    final result = words.values.toList();
    await _save(result);
    return result;
  });

  Future<void> update(CapturedWord word, {String? translation}) =>
      _exclusive(() async {
        final words = await load();
        final i = words.indexWhere((w) => w.identity == word.identity);
        if (i == -1) return;
        words[i] = translation == null
            ? word
            : words[i].copyWith(translation: translation.trim());
        await _save(words);
      });

  Future<void> saveReview(CapturedWord reviewed) => _exclusive(() async {
    final words = await load();
    final index = words.indexWhere((w) => w.identity == reviewed.identity);
    if (index == -1) throw StateError('This word was removed.');
    words[index] = words[index].withReviewFrom(reviewed);
    await _save(words);
  });

  Future<void> renameBook(String from, String to) => _exclusive(() async {
    final words = await load();
    await _save([
      for (final word in words)
        word.bookId == from ? word.copyWith(bookId: to) : word,
    ]);
  });

  Future<void> removeCollection(String collectionKey) => _exclusive(() async {
    final words = await load();
    words.removeWhere((word) => word.collectionKey == collectionKey);
    await _save(words);
  });

  Future<void> remove(CapturedWord word) => _exclusive(() async {
    final words = await load();
    words.removeWhere((w) => w.identity == word.identity);
    await _save(words);
  });
}
