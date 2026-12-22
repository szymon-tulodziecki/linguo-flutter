part of 'study_preferences.dart';

extension StudyCurrentSet on StudyPreferences {
  LearningPath path(List<CapturedWord> words) => LearningPath.of(
    words,
    optionsFor: collection,
    chosen: currentSet?.collection,
    rhythm: rhythm,
  );

  Future<void> chooseBook(WordCollection book) =>
      _change((draft) => draft._chooseBook(book));

  void _chooseBook(WordCollection book) {
    final options = collection(book.id);
    final sets = options.setsFor(book);
    if (sets.isEmpty) return;
    _collections[book.id] = options.withStoredSets(book);
    currentSet = (collection: book.id, set: sets.first.id);
  }

  void _keepBook(WordCollection book) {
    if (currentSet?.collection == book.id) _chooseBook(book);
  }
}

SetRef? _setRefFrom(Object? json) => switch (json) {
  {'collection': final String collection, 'set': final String set} => (
    collection: collection,
    set: set,
  ),
  _ => null,
};
