part of 'study_preferences.dart';

extension StudySetOptions on StudyPreferences {
  Future<void> forgetCollection(String id) =>
      _change(updateCollections: (collections) => collections.remove(id));

  Future<void> editSets(
    WordCollection collection,
    List<SetCopy> Function(List<SetCopy>) edit, {
    String? detach,
  }) => _change(
    id: collection.id,
    update: (old) => CollectionOptions(
      size: old.size,
      layout: edit(old.setsFor(collection)),
      detached: {...old.detached, ?detach}.toList(),
    ),
  );

  Future<void> removeSetWord(
    WordCollection collection,
    String id,
    String word,
  ) => editSets(
    collection,
    (sets) => [
      for (final set in sets)
        if (set.id == id)
          SetCopy(
            id: set.id,
            title: set.title,
            words: set.words.where((member) => member != word).toList(),
          )
        else
          set,
    ],
    detach: word,
  );
  Future<void> restoreSetWord(
    WordCollection collection,
    String id,
    String word,
    int index,
  ) => editSets(
    collection,
    (sets) => [
      for (final set in sets)
        if (set.id == id && !set.words.contains(word))
          SetCopy(
            id: id,
            title: set.title,
            words: [...set.words]
              ..insert(index.clamp(0, set.words.length), word),
          )
        else
          set,
    ],
  );

  Future<void> renameSet(WordCollection collection, String id, String title) =>
      editSets(
        collection,
        (sets) => [
          for (final set in sets)
            if (set.id == id)
              SetCopy(id: id, title: title.trim(), words: set.words)
            else
              set,
        ],
      );

  Future<void> deleteSet(WordCollection collection, String id) => _change(
    id: collection.id,
    update: (old) {
      final sets = old.setsFor(collection);
      return CollectionOptions(
        size: old.size,
        layout: [
          for (final set in sets)
            if (set.id != id) set,
        ],
        detached: {
          ...old.detached,
          for (final set in sets)
            if (set.id == id) ...set.words,
        }.toList(),
      );
    },
  );

  Future<void> mergeSets(
    WordCollection collection,
    String base,
    Set<String> selected,
  ) => editSets(collection, (current) {
    final combined = {
      for (final set in current)
        if (selected.contains(set.id)) ...set.words,
    };
    return [
      for (final set in current)
        if (set.id == base)
          SetCopy(id: set.id, title: set.title, words: combined.toList())
        else if (!selected.contains(set.id))
          set,
    ];
  });

  Future<void> setSize(String id, int size, {WordCollection? collection}) {
    if (!CollectionOptions.sizes.contains(size)) {
      throw ArgumentError.value(size);
    }
    return _change(id: id, update: (old) => old.resized(size, collection));
  }

  Future<void> duplicate(String id, String title, Iterable<String> words) =>
      _change(
        id: id,
        update: (old) => CollectionOptions(
          size: old.size,
          copies: [
            ...old.copies,
            SetCopy(
              id: DateTime.now().microsecondsSinceEpoch.toString(),
              title: '$title · copy ${old.copies.length + 1}',
              words: words.toSet().toList(),
            ),
          ],
        ),
      );
  Future<void> removeCopy(String id, String copyId) => _change(
    id: id,
    update: (old) => CollectionOptions(
      size: old.size,
      copies: old.copies.where((c) => c.id != copyId).toList(),
    ),
  );
}
