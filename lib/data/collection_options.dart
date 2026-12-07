import 'package:flutter/foundation.dart' show listEquals;

import 'word_collection.dart';

class SetCopy {
  const SetCopy({required this.id, required this.title, required this.words});
  final String id;
  final String title;
  final List<String> words;
  Map<String, dynamic> toJson() => {'id': id, 'title': title, 'words': words};
  factory SetCopy.fromJson(Map<String, dynamic> json) => SetCopy(
    id: json['id'] as String,
    title: json['title'] as String,
    words: List<String>.from(json['words'] as List),
  );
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
          SetCopy(
            id: 'batch-${index + 1}',
            title: 'Set ${index + 1}',
            words: batch.map((w) => w.identity).toList(),
          ),
        ...copies,
      ];
    }
    final sets = [...stored];
    final assigned = {...detached, for (final set in sets) ...set.words};
    final incoming = collection.words.where(
      (w) => w.autoBatch && !assigned.contains(w.identity),
    );
    var index = sets.fold(0, (max, set) {
      final number = int.tryParse(set.id.replaceFirst('batch-', '')) ?? 0;
      return set.id.startsWith('batch-') && number > max ? number : max;
    });
    for (final word in incoming) {
      if (sets.isEmpty ||
          !sets.last.id.startsWith('batch-') ||
          sets.last.words.length >= size) {
        index++;
        sets.add(SetCopy(id: 'batch-$index', title: 'Set $index', words: []));
      }
      final last = sets.removeLast();
      sets.add(
        SetCopy(
          id: last.id,
          title: last.title,
          words: [...last.words, word.identity],
        ),
      );
    }
    return sets;
  }

  CollectionOptions resized(int newSize, WordCollection? collection) {
    final stored = layout;
    if (stored == null || collection == null) {
      return CollectionOptions(
        size: newSize,
        layout: stored,
        copies: copies,
        detached: detached,
      );
    }
    final defaults = {
      for (final set in CollectionOptions(size: size).setsFor(collection))
        set.id: set,
    };
    final preserved = <SetCopy>[];
    final regroup = <String>[];
    for (final set in setsFor(collection)) {
      final original = defaults[set.id];
      if (original != null &&
          set.title == original.title &&
          listEquals(set.words, original.words)) {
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
      } while (used.contains('batch-$number'));
      batches.add(
        SetCopy(
          id: 'batch-$number',
          title: 'Set $number',
          words: regroup.sublist(
            start,
            (start + newSize).clamp(0, regroup.length),
          ),
        ),
      );
    }
    return CollectionOptions(
      size: newSize,
      layout: [...batches, ...preserved],
      detached: detached,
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
