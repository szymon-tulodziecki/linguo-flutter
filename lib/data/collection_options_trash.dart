part of 'collection_options.dart';

extension TrashedSets on CollectionOptions {
  bool holdsElsewhere(
    WordCollection collection,
    String setId,
    String identity,
  ) =>
      setsFor(collection)
          .any((set) => set.id != setId && set.words.contains(identity));

  CollectionOptions withoutSet(
    WordCollection collection,
    String setId, {
    DateTime? trashedAt,
  }) {
    final removed = setsFor(collection).where((set) => set.id == setId);
    return _withSets(
      collection,
      (sets) => [
        for (final set in sets)
          if (set.id != setId) set,
      ],
      detach: [
        for (final set in removed)
          for (final identity in set.words)
            if (trashedAt != null || collection.contains(identity)) identity,
      ],
      trash: [
        ...trash,
        if (trashedAt != null)
          for (final set in removed) set.copyWith(removedAt: () => trashedAt),
      ],
    );
  }

  CollectionOptions withRestoredSet(WordCollection collection, String setId) {
    final removed = trash.where((set) => set.id == setId).firstOrNull;
    if (removed == null) return this;
    final restored = removed.copyWith(removedAt: () => null);
    return _withSets(
      collection,
      (sets) => sets.toList()..insert(_placeOf(restored, sets), restored),
      attach: restored.words,
      trash: [
        for (final set in trash)
          if (set.id != setId) set,
      ],
    );
  }

  static int _placeOf(SetCopy set, List<SetCopy> among) {
    final number = set.batchNumber;
    if (number == null) return among.length;
    final later = among.indexWhere(
      (other) => (other.batchNumber ?? 0) > number,
    );
    return later < 0 ? among.length : later;
  }
}
