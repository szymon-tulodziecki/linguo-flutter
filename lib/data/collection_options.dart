import 'set_copy.dart';
import 'word_collection.dart';

export 'set_copy.dart';

class CollectionOptions {
  const CollectionOptions({
    this.size = defaultSize,
    this.copies = const [],
    this.layout,
    this.detached = const [],
  });
  final int size;
  final List<SetCopy> copies;
  final List<SetCopy>? layout;
  final List<String> detached;

  List<SetCopy> setsFor(WordCollection collection) {
    final stored = layout;
    if (stored == null) {
      final automatic = WordCollection(
        id: collection.id,
        title: collection.title,
        words: collection.words.where((word) => word.autoBatch).toList(),
      );
      return [
        for (final (index, batch) in automatic.batchesOf(size).indexed)
          SetCopy.batch(index + 1, batch.map((w) => w.identity).toList()),
        ...copies,
      ];
    }
    final sets = [...stored];
    final assigned = {...detached, for (final set in sets) ...set.words};
    final incoming = collection.words.where(
      (w) => w.autoBatch && !assigned.contains(w.identity),
    );
    var index = _highestBatchNumber(sets);
    for (final word in incoming) {
      if (sets.isEmpty || !sets.last.fills || sets.last.words.length >= size) {
        do {
          index++;
        } while (sets.any((set) => set.id == '$batchPrefix$index'));
        sets.add(SetCopy.batch(index, []));
      }
      final last = sets.removeLast();
      sets.add(last.copyWith(words: [...last.words, word.identity]));
    }
    return sets;
  }

  static int _highestBatchNumber(List<SetCopy> sets) =>
      sets.fold(0, (max, set) {
        if (!set.id.startsWith(batchPrefix)) return max;
        final number = int.tryParse(set.id.substring(batchPrefix.length)) ?? 0;
        return number > max ? number : max;
      });

  CollectionOptions resized(int newSize, WordCollection collection) {
    if (layout == null) {
      return CollectionOptions(
        size: newSize,
        copies: copies,
        detached: detached,
      );
    }
    final preserved = <SetCopy>[];
    final regroup = <String>[];
    for (final set in setsFor(collection)) {
      if (set.fills) {
        regroup.addAll(set.words);
      } else {
        preserved.add(set);
      }
    }
    final used = preserved.map((set) => set.id).toSet();
    final batches = <SetCopy>[];
    var number = 0;
    for (var start = 0; start < regroup.length; start += newSize) {
      do {
        number++;
      } while (used.contains('$batchPrefix$number'));
      batches.add(
        SetCopy.batch(
          number,
          regroup.sublist(start, (start + newSize).clamp(0, regroup.length)),
        ),
      );
    }
    return CollectionOptions(
      size: newSize,
      layout: [...batches, ...preserved],
      detached: detached,
    );
  }

  CollectionOptions _withSets(
    WordCollection collection,
    List<SetCopy> Function(List<SetCopy>) edit, {
    Iterable<String> detach = const [],
    String? attach,
  }) => CollectionOptions(
    size: size,
    layout: edit(setsFor(collection)),
    detached: ({...detached, ...detach}..remove(attach)).toList(),
  );

  CollectionOptions _withSet(
    WordCollection collection,
    String setId,
    SetCopy Function(SetCopy) edit, {
    Iterable<String> detach = const [],
    String? attach,
  }) => _withSets(
    collection,
    (sets) => [for (final set in sets) set.id == setId ? edit(set) : set],
    detach: detach,
    attach: attach,
  );

  CollectionOptions withoutSetWord(
    WordCollection collection,
    String setId,
    String identity,
  ) => _withSet(
    collection,
    setId,
    (set) => set.copyWith(
      words: set.words.where((member) => member != identity).toList(),
    ),
    detach: [identity],
  );

  CollectionOptions withRestoredSetWord(
    WordCollection collection,
    String setId,
    String identity,
    int index,
  ) => _withSet(
    collection,
    setId,
    (set) => set.words.contains(identity)
        ? set
        : set.copyWith(
            words: [...set.words]
              ..insert(index.clamp(0, set.words.length), identity),
          ),
    attach: identity,
  );

  CollectionOptions withSetWord(
    WordCollection collection,
    String setId,
    String identity,
  ) => _withSet(
    collection,
    setId,
    (set) => set.copyWith(words: {...set.words, identity}.toList()),
  );

  CollectionOptions withoutWord(WordCollection collection, String identity) =>
      _withSets(
        collection,
        (sets) => [
          for (final set in sets)
            set.copyWith(
              words: set.words.where((member) => member != identity).toList(),
            ),
        ],
        attach: identity,
      );

  CollectionOptions withRenamedSet(
    WordCollection collection,
    String setId,
    String title,
  ) => _withSet(
    collection,
    setId,
    (set) => set.copyWith(title: title.trim(), automatic: false),
  );

  CollectionOptions withLearnedSet(
    WordCollection collection,
    String setId, {
    required bool learned,
  }) => _withSet(collection, setId, (set) => set.copyWith(learned: learned));

  CollectionOptions withoutSet(WordCollection collection, String setId) {
    final removed = setsFor(collection).where((set) => set.id == setId);
    return _withSets(
      collection,
      (sets) => [
        for (final set in sets)
          if (set.id != setId) set,
      ],
      detach: [for (final set in removed) ...set.words],
    );
  }

  CollectionOptions withMergedSets(
    WordCollection collection,
    String baseId,
    Set<String> selected,
  ) => _withSets(collection, (sets) {
    final combined = {
      for (final set in sets)
        if (selected.contains(set.id)) ...set.words,
    };
    return [
      for (final set in sets)
        if (set.id == baseId)
          set.copyWith(
            words: combined.toList(),
            automatic: false,
            learned: sets
                .where((item) => selected.contains(item.id))
                .every((item) => item.learned),
          )
        else if (!selected.contains(set.id))
          set,
    ];
  });

  CollectionOptions withAddedSet(WordCollection collection, SetCopy added) =>
      _withSets(collection, (sets) => [...sets, added]);

  CollectionOptions withIdentities(String Function(String) rename) {
    SetCopy renamed(SetCopy set) =>
        set.copyWith(words: set.words.map(rename).toList());
    return CollectionOptions(
      size: size,
      copies: copies.map(renamed).toList(),
      layout: layout?.map(renamed).toList(),
      detached: detached.map(rename).toList(),
    );
  }

  static const defaultSize = 20;
  static const sizes = [5, 10, 15, 20, 30, 50];
  Map<String, dynamic> toJson() => {
    if (layout != null) 'layout': layout!.map((s) => s.toJson()).toList(),
    if (detached.isNotEmpty) 'detached': detached,
    'copies': copies.map((c) => c.toJson()).toList(),
  };
  factory CollectionOptions.fromJson(
    Map<String, dynamic> json, {
    required int size,
  }) => CollectionOptions(
    size: size,
    layout: (json['layout'] as List?)
        ?.map((e) => SetCopy.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList(),
    detached: List<String>.from(json['detached'] as List? ?? []),
    copies: (json['copies'] as List? ?? [])
        .map((c) => SetCopy.fromJson(Map<String, dynamic>.from(c as Map)))
        .toList(),
  );
}
