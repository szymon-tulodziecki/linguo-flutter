part of 'study_preferences.dart';

extension StudySetOptions on StudyPreferences {
  Future<void> forgetCollection(String id) =>
      _change((draft) => draft._collections.remove(id));

  Future<void> removeSetWord(
    WordCollection collection,
    String setId,
    String identity,
  ) => _changeCollection(
    collection.id,
    (options) => options.withoutSetWord(collection, setId, identity),
  );

  Future<void> restoreSetWord(
    WordCollection collection,
    String setId,
    String identity,
    int index,
  ) => _changeCollection(
    collection.id,
    (options) =>
        options.withRestoredSetWord(collection, setId, identity, index),
  );

  Future<void> addSetWord(
    WordCollection collection,
    String setId,
    String identity,
  ) => _changeCollection(
    collection.id,
    (options) => options.withSetWord(collection, setId, identity),
  );

  Future<void> removeWord(WordCollection collection, String identity) =>
      _changeCollection(
        collection.id,
        (options) => options.withoutWord(collection, identity),
      );

  Future<void> renameSet(
    WordCollection collection,
    String setId,
    String title,
  ) => _changeCollection(
    collection.id,
    (options) => options.withRenamedSet(collection, setId, title),
  );

  Future<void> deleteSet(
    WordCollection collection,
    String setId,
    List<CapturedWord> words,
  ) => _change((draft) {
    final options = draft.collection(collection.id);
    draft._moveCurrentSet(
      draft.path(words).current?.ref,
      collection.id,
      (current) =>
          current == setId ? options.setAfter(collection, setId)?.id : current,
    );
    draft._collections[collection.id] = options.withoutSet(collection, setId);
  });

  Future<void> mergeSets(
    WordCollection collection,
    String baseId,
    Set<String> selected,
    List<CapturedWord> words,
  ) => _change((draft) {
    draft._moveCurrentSet(
      draft.path(words).current?.ref,
      collection.id,
      (current) => selected.contains(current) ? baseId : current,
    );
    draft._collections[collection.id] = draft
        .collection(collection.id)
        .withMergedSets(collection, baseId, selected);
  });

  Future<void> duplicateSet(WordCollection collection, SetCopy set) =>
      _changeCollection(
        collection.id,
        (options) => options.withAddedSet(collection, set.duplicate()),
      );

  Future<void> setWordsPerSet(int size, List<CapturedWord> words) {
    if (!CollectionOptions.sizes.contains(size)) {
      throw ArgumentError.value(size);
    }
    return _change((draft) {
      final next = draft._resize(size, words);
      draft.wordsPerSet = size;
      if (next == null) return;
      final ref = (collection: next.collection.id, set: next.set);
      if (draft.currentSet != null || draft.path(words).current?.ref != ref) {
        draft._choose(next.collection, next.set);
      }
    });
  }

  ({WordCollection collection, String set})? _resize(
    int size,
    List<CapturedWord> words,
  ) {
    final learning = path(words).current?.ref;
    ({WordCollection collection, String set})? next;
    for (final collection in WordCollection.group(words)) {
      final isCurrent = learning?.collection == collection.id;
      if (!isCurrent && !_collections.containsKey(collection.id)) continue;
      final before = this.collection(collection.id);
      final after = before.resized(size, collection);
      _collections[collection.id] = after;
      final set = isCurrent
          ? after.setContinuing(before, learning!.set, collection)
          : null;
      if (set != null) next = (collection: collection, set: set.id);
    }
    return next;
  }
}
