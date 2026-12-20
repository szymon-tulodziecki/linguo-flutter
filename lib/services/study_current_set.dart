part of 'study_preferences.dart';

extension StudyCurrentSet on StudyPreferences {
  LearningPath path(List<CapturedWord> words) =>
      LearningPath.of(words, optionsFor: collection, chosen: currentSet);

  Future<void> learnSet(WordCollection collection, String setId) =>
      _change((draft) => draft._choose(collection, setId));

  Future<void> markSetLearned(
    WordCollection collection,
    String setId,
    List<CapturedWord> words,
  ) {
    final ref = (collection: collection.id, set: setId);
    if (path(words).find(ref)?.canBeMarkedLearned != true) {
      throw StateError('The set is not practised enough.');
    }
    return _change((draft) {
      final path = draft.path(words);
      draft._mark(collection, setId, learned: true);
      if (path.current?.ref != ref) return;
      final next = path.next;
      if (next == null) {
        draft.currentSet = null;
      } else {
        draft._choose(next.collection, next.set.id);
      }
    });
  }

  void _choose(WordCollection collection, String setId) {
    _mark(collection, setId, learned: false);
    currentSet = (collection: collection.id, set: setId);
  }

  void _mark(
    WordCollection collection,
    String setId, {
    required bool learned,
  }) => _collections[collection.id] = this
      .collection(collection.id)
      .withLearnedSet(collection, setId, learned: learned);

  void _moveCurrentSet(
    SetRef? current,
    String collectionId,
    String? Function(String) moved,
  ) {
    if (current == null || current.collection != collectionId) return;
    final set = moved(current.set);
    currentSet = set == null ? null : (collection: collectionId, set: set);
  }
}

SetRef? _setRefFrom(Object? json) => switch (json) {
  {'collection': final String collection, 'set': final String set} => (
    collection: collection,
    set: set,
  ),
  _ => null,
};
