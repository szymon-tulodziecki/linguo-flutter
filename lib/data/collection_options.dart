import 'word_collection.dart';

const _batchPrefix = 'batch-';

class SetCopy {
  const SetCopy({
    required this.id,
    required this.title,
    required this.words,
    this.automatic = false,
  });

  factory SetCopy.batch(int number, List<String> words) => SetCopy(
    id: '$_batchPrefix$number',
    title: 'Set $number',
    words: words,
    automatic: true,
  );

  final String id;
  final String title;
  final List<String> words;
  final bool automatic;

  SetCopy copyWith({String? title, List<String>? words, bool? automatic}) =>
      SetCopy(
        id: id,
        title: title ?? this.title,
        words: words ?? this.words,
        automatic: automatic ?? this.automatic,
      );

  /// A same-language copy shares the words and their review history.
  SetCopy duplicate() =>
      SetCopy(id: newSetId(), title: copyTitle(title), words: [...words]);

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'words': words,
    'automatic': automatic,
  };

  factory SetCopy.fromJson(Map<String, dynamic> json) {
    final id = json['id'] as String;
    final title = json['title'] as String;
    final number = id.startsWith(_batchPrefix)
        ? int.tryParse(id.substring(_batchPrefix.length))
        : null;
    return SetCopy(
      id: id,
      title: title,
      words: List<String>.from(json['words'] as List),
      // Layouts saved before the flag existed: an untouched batch keeps its
      // generated id and title.
      automatic:
          json['automatic'] as bool? ??
          (number != null && title == 'Set $number'),
    );
  }
}

class CollectionOptions {
  const CollectionOptions({
    this.size = 20,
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
      if (sets.isEmpty ||
          !sets.last.automatic ||
          sets.last.words.length >= size) {
        do {
          index++;
        } while (sets.any((set) => set.id == '$_batchPrefix$index'));
        sets.add(SetCopy.batch(index, []));
      }
      final last = sets.removeLast();
      sets.add(last.copyWith(words: [...last.words, word.identity]));
    }
    return sets;
  }

  static int _highestBatchNumber(List<SetCopy> sets) =>
      sets.fold(0, (max, set) {
        if (!set.id.startsWith(_batchPrefix)) return max;
        final number = int.tryParse(set.id.substring(_batchPrefix.length)) ?? 0;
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
      if (set.automatic) {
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
      } while (used.contains('$_batchPrefix$number'));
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

  /// The word stays out of automatic sets until it is restored.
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

  /// A word deleted from the vocabulary leaves every set and may join
  /// automatic sets again when it is captured anew.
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

  /// The set's words stay in the vocabulary but leave automatic sets.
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
          set.copyWith(words: combined.toList(), automatic: false)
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

  static const sizes = [5, 10, 15, 20, 30, 50];
  Map<String, dynamic> toJson() => {
    'size': size,
    if (layout != null) 'layout': layout!.map((s) => s.toJson()).toList(),
    if (detached.isNotEmpty) 'detached': detached,
    'copies': copies.map((c) => c.toJson()).toList(),
  };
  factory CollectionOptions.fromJson(Map<String, dynamic> json) =>
      CollectionOptions(
        size: sizes.contains(json['size']) ? json['size'] as int : 20,
        layout: (json['layout'] as List?)
            ?.map((e) => SetCopy.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList(),
        detached: List<String>.from(json['detached'] as List? ?? []),
        copies: (json['copies'] as List? ?? [])
            .map((c) => SetCopy.fromJson(Map<String, dynamic>.from(c as Map)))
            .toList(),
      );
}

String newSetId() => DateTime.now().microsecondsSinceEpoch.toString();

String copyTitle(String title) => '$title · copy';
