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

  Future<void> storeSets(WordCollection collection) => _changeCollection(
    collection.id,
    (options) => options.withStoredSets(collection),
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

  Future<void> deleteSet(WordCollection collection, String setId) =>
      _change((draft) {
        draft._collections[collection.id] = draft
            .collection(collection.id)
            .withoutSet(collection, setId, trashedAt: DateTime.now());
        draft._keepBook(collection);
      });

  Future<void> restoreSet(WordCollection collection, String setId) =>
      _change((draft) {
        draft._collections[collection.id] = draft
            .collection(collection.id)
            .withRestoredSet(collection, setId);
        draft._keepBook(collection);
      });

  Iterable<({String collection, SetCopy set})> get removedSets sync* {
    for (final MapEntry(:key, :value) in _collections.entries) {
      for (final set in value.trash) {
        yield (collection: key, set: set);
      }
    }
  }

  Future<void> mergeSets(
    WordCollection collection,
    String baseId,
    Set<String> selected,
  ) => _change((draft) {
    draft._collections[collection.id] = draft
        .collection(collection.id)
        .withMergedSets(collection, baseId, selected);
    draft._keepBook(collection);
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
      draft.wordsPerSet = size;
      for (final collection in WordCollection.group(words)) {
        final options = draft._collections[collection.id];
        if (options == null) continue;
        draft._collections[collection.id] = options.resized(size, collection);
        draft._keepBook(collection);
      }
    });
  }
}
