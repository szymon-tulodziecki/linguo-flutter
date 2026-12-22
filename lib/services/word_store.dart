import '../data/captured_word.dart';
import '../data/context_card.dart';
import '../data/vocabulary.dart';

class WordStore {
  WordStore(List<CapturedWord> words) : _vocabulary = Vocabulary(words);
  Vocabulary _vocabulary;
  Future<void> _pending = Future.value();

  Future<T> _exclusive<T>(T Function(Vocabulary vocabulary) operation) {
    final result = _pending.then((_) => operation(_vocabulary));
    _pending = result.then<void>((_) {}, onError: (Object _, StackTrace _) {});
    return result;
  }

  Future<void> _replace(Vocabulary Function(Vocabulary vocabulary) edit) =>
      _exclusive((vocabulary) => _vocabulary = edit(vocabulary));

  Future<List<CapturedWord>> load() async => _vocabulary.kept;

  Future<List<CapturedWord>> loadAll() async => _vocabulary.words;

  Future<bool> isTrashed(CapturedWord word) async =>
      _vocabulary.find(word.identity)?.removedAt != null;

  Future<bool> add(CapturedWord word) => _exclusive((vocabulary) {
    final (next, added) = vocabulary.withAdded(word);
    _vocabulary = next;
    return added;
  });

  Future<void> addToSet(CapturedWord word, {required bool mustBeNew}) =>
      _replace(
        (vocabulary) => vocabulary.withSetEntry(word, mustBeNew: mustBeNew),
      );

  Future<List<CapturedWord>> saveTranslations(
    List<CapturedWord> translations,
  ) => _exclusive(
    (vocabulary) =>
        (_vocabulary = vocabulary.withTranslations(translations)).kept,
  );

  Future<void> applyContextCards(Map<String, ContextCard> cards) =>
      _replace((vocabulary) => vocabulary.withContextCards(cards));

  Future<void> applySuggestion(CapturedWord suggested) =>
      _replace((vocabulary) => vocabulary.withSuggestion(suggested));

  Future<void> applyWordTranslation(CapturedWord word, String translation) =>
      _replace(
        (vocabulary) =>
            vocabulary.withWordTranslation(word.captureKey, translation),
      );

  Future<void> update(CapturedWord word, {String? translation}) => _replace(
    (vocabulary) => vocabulary.withUpdated(word, translation: translation),
  );

  Future<void> saveReview(CapturedWord reviewed) =>
      _replace((vocabulary) => vocabulary.withReview(reviewed));

  Future<void> removeCollection(String collectionKey) =>
      _replace((vocabulary) => vocabulary.withoutCollection(collectionKey));

  Future<void> trash(CapturedWord word, DateTime at) =>
      _replace((vocabulary) => vocabulary.withRemoval(word, at));

  Future<void> restore(CapturedWord word) =>
      _replace((vocabulary) => vocabulary.withRemoval(word, null));

  Future<bool> holdsOnlyCapture(CapturedWord word) async =>
      _vocabulary.holdsOnlyCapture(word);

  Future<void> remove(CapturedWord word) =>
      _replace((vocabulary) => vocabulary.without(word));
}
