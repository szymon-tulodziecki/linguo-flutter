import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';

import 'study_account.dart';

import '../data/collection_options.dart';
import '../data/word_collection.dart';

part 'study_set_options.dart';
part 'study_set_languages.dart';

StudyPreferences get studyPreferences => activeStudy.preferences;

class StudyPreferences extends ChangeNotifier {
  StudyPreferences({File? file, this.account}) : _override = file;
  final StudyAccount? account;
  final File? _override;
  String cardDesign = 'botanical';
  bool retypeMistakes = true;
  bool einkMode = false;
  bool compactInterface = false;
  Map<String, CollectionOptions> _collections = {};
  Future<void> _pending = Future.value();
  bool _loaded = false;
  CollectionOptions collection(String id) =>
      _collections[id] ?? const CollectionOptions();

  Future<void> load() async {
    if (_loaded) return;
    final file = _override;
    if (file != null && await file.exists()) {
      restore(jsonDecode(await file.readAsString()) as Map<String, dynamic>);
    }
    _loaded = true;
  }

  Map<String, dynamic> toJson() => {
    'cardDesign': cardDesign,
    'retypeMistakes': retypeMistakes,
    'einkMode': einkMode,
    'compactInterface': compactInterface,
    'collections': _collections.map(
      (key, value) => MapEntry(key, value.toJson()),
    ),
  };

  void restore(Map<String, dynamic> data) {
    final design = data['cardDesign'];
    retypeMistakes = data['retypeMistakes'] as bool? ?? true;
    einkMode = data['einkMode'] as bool? ?? false;
    compactInterface = data['compactInterface'] as bool? ?? false;
    cardDesign = design == 'celestial' ? 'celestial' : 'botanical';
    _collections = (data['collections'] as Map<String, dynamic>? ?? {}).map(
      (key, value) => MapEntry(
        key,
        CollectionOptions.fromJson(Map<String, dynamic>.from(value as Map)),
      ),
    );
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
    final owner = account;
    if (owner != null) {
      return owner.edit(
        (_, draft) => draft._change(
          design: design,
          retype: retype,
          eink: eink,
          compact: compact,
          id: id,
          updateCollections: updateCollections,
          update: update,
        ),
      );
    }
    final result = _pending.then((_) async {
      await load();
      final next = {..._collections};
      if (id != null) next[id] = update!(collection(id));
      updateCollections?.call(next);
      final file = _override;
      if (file != null) {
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
      }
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
}
