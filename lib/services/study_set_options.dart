part of 'study_preferences.dart';

extension StudySetOptions on StudyPreferences {
  Future<void> forgetCollection(String id) =>
      _change(updateCollections: (collections) => collections.remove(id));

  Future<void> editSets(
    WordCollection collection,
    List<SetCopy> Function(List<SetCopy>) edit, {
    String? detach,
    String? attach,
  }) => _change(
    id: collection.id,
    update: (old) => CollectionOptions(
      size: old.size,
      layout: edit(old.setsFor(collection)),
      detached: ({...old.detached, ?detach}..remove(attach)).toList(),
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
          set.copyWith(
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
          set.copyWith(
            words: [...set.words]
              ..insert(index.clamp(0, set.words.length), word),
          )
        else
          set,
    ],
    attach: word,
  );

  Future<void> renameSet(WordCollection collection, String id, String title) =>
      editSets(
        collection,
        (sets) => [
          for (final set in sets)
            if (set.id == id)
              set.copyWith(title: title.trim(), automatic: false)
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
          set.copyWith(words: combined.toList(), automatic: false)
        else if (!selected.contains(set.id))
          set,
    ];
  });

  /// Adds a same-language copy that shares the words and review history.
  Future<void> duplicateSet(WordCollection collection, SetCopy set) =>
      editSets(
        collection,
        (sets) => [
          ...sets,
          SetCopy(id: newSetId(), title: copyTitle(set.title), words: [
            ...set.words,
          ]),
        ],
      );

  Future<void> setSize(WordCollection collection, int size) {
    if (!CollectionOptions.sizes.contains(size)) {
      throw ArgumentError.value(size);
    }
    return _change(
      id: collection.id,
      update: (old) => old.resized(size, collection),
    );
  }
}

String newSetId() => DateTime.now().microsecondsSinceEpoch.toString();

String copyTitle(String title) => '$title · copy';
