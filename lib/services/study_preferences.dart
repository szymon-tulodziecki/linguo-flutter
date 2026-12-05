import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

import '../data/collection_options.dart';
import '../data/word_collection.dart';

final studyPreferences = StudyPreferences();

/// Local UI/deck preferences. Set copies reference words, not duplicate records.
class StudyPreferences extends ChangeNotifier {
  StudyPreferences({File? file}) : _override = file;
  final File? _override;
  String cardDesign = 'botanical';
  bool retypeMistakes = true;
  bool einkMode = false;
  bool compactInterface = false;
  Map<String, CollectionOptions> _collections = {};
  Future<void> _pending = Future.value();
  bool _loaded = false;
  Future<File> _file() async =>
      _override ??
      File(
        '${(await getApplicationDocumentsDirectory()).path}/study-preferences.json',
      );
  CollectionOptions collection(String id) =>
      _collections[id] ?? const CollectionOptions();

  Future<void> load() async {
    if (_loaded) return;
    final file = await _file();
    if (await file.exists()) {
      final data =
          jsonDecode(await file.readAsString()) as Map<String, dynamic>;
      final design = data['cardDesign'];
      retypeMistakes = data['retypeMistakes'] as bool? ?? true;
      einkMode = data['einkMode'] as bool? ?? false;
      compactInterface = data['compactInterface'] as bool? ?? false;
      if (design == 'botanical' || design == 'celestial') {
        cardDesign = design as String;
      }
      _collections = (data['collections'] as Map<String, dynamic>? ?? {}).map(
        (key, value) => MapEntry(
          key,
          CollectionOptions.fromJson(Map<String, dynamic>.from(value as Map)),
        ),
      );
    }
    _loaded = true;
    notifyListeners();
  }

  Future<void> _change({
    String? design,
    bool? retype,
    bool? eink,
    bool? compact,
    String? id,
    void Function(Map<String, CollectionOptions>)? updateCollections,
    CollectionOptions Function(CollectionOptions)? update,
  }) {
    final result = _pending.then((_) async {
      await load();
      final next = {..._collections};
      if (id != null) next[id] = update!(collection(id));
      updateCollections?.call(next);
      final file = await _file();
      await file.parent.create(recursive: true);
      final temporary = File('${file.path}.tmp');
      await temporary.writeAsString(
        jsonEncode({
          'cardDesign': design ?? cardDesign,
          'retypeMistakes': retype ?? retypeMistakes,
          'einkMode': eink ?? einkMode,
          'compactInterface': compact ?? compactInterface,
          'collections': next.map(
            (key, value) => MapEntry(key, value.toJson()),
          ),
        }),
        flush: true,
      );
      await temporary.rename(file.path);
      cardDesign = design ?? cardDesign;
      retypeMistakes = retype ?? retypeMistakes;
      einkMode = eink ?? einkMode;
      compactInterface = compact ?? compactInterface;
      _collections = next;
      notifyListeners();
    });
    _pending = result.then<void>((_) {}, onError: (Object _, StackTrace _) {});
    return result;
  }

  Future<void> setDesign(String design) {
    if (!['botanical', 'celestial'].contains(design)) {
      throw ArgumentError.value(design);
    }
    return _change(design: design);
  }

  Future<void> setRetypeMistakes(bool value) => _change(retype: value);

  Future<void> setEinkMode(bool value) => _change(eink: value);

  Future<void> setCompactInterface(bool value) => _change(compact: value);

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

  Future<void> storeTranslatedSet(
    WordCollection source,
    String sourceId,
    WordCollection destination,
    SetCopy translated, {
    required bool duplicate,
  }) => _change(
    updateCollections: (collections) {
      final targetOptions = collection(destination.id);
      collections[destination.id] = CollectionOptions(
        size: targetOptions.size,
        detached: targetOptions.detached,
        layout: [...targetOptions.setsFor(destination), translated],
      );
      if (!duplicate) {
        final options = collection(source.id);
        final sets = options.setsFor(source);
        collections[source.id] = CollectionOptions(
          size: options.size,
          layout: sets.where((set) => set.id != sourceId).toList(),
          detached: {
            ...options.detached,
            ...sets.firstWhere((set) => set.id == sourceId).words,
          }.toList(),
        );
      }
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

  Future<void> setSize(String id, int size) {
    if (!CollectionOptions.sizes.contains(size)) {
      throw ArgumentError.value(size);
    }
    return _change(
      id: id,
      update: (old) => CollectionOptions(size: size, copies: old.copies),
    );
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
