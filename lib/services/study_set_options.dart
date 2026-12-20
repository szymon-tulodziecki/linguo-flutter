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
      final learning = draft.path(words).current?.ref;
      for (final collection in WordCollection.group(words)) {
        final before = draft._collections[collection.id];
        if (before == null) continue;
        final after = before.resized(size, collection);
        draft._moveCurrentSet(
          learning,
          collection.id,
          (current) => after.setContinuing(before, current, collection)?.id,
        );
        draft._collections[collection.id] = after;
      }
      draft.wordsPerSet = size;
    });
  }
}
