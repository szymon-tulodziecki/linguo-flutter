import 'package:material_ui/material_ui.dart';

import '../data/captured_word.dart';
import '../data/collection_options.dart';
import '../data/word_collection.dart';
import '../services/study_preferences.dart';
import '../theme/app_theme.dart';
import '../theme/eink_theme.dart';
import '../utils/plural.dart';
import '../widgets/learning/session_message.dart';
import '../widgets/sets/removed_word_row.dart';
import '../widgets/sets/set_options_menu.dart';
import '../widgets/sets/set_edit_dialogs.dart';
import '../widgets/sets/set_word_row.dart';
import '../widgets/sets/set_word_table.dart';
import '../app/study_scope.dart';
import '../services/study.dart';

class SetEditorScreen extends StatefulWidget {
  const SetEditorScreen({
    super.key,
    required this.collection,
    required this.setId,
  });
  final WordCollection collection;
  final String setId;
  @override
  State<SetEditorScreen> createState() => _SetEditorScreenState();
}

class _SetEditorScreenState extends State<SetEditorScreen> {
  late final Study _study = StudyScope.of(context);
  late WordCollection collection = widget.collection;
  bool saving = false;
  List<String> _order = const [];
  final _removed = <String>{};
  final _trashed = <String>{};
  bool _closing = false;
  List<SetCopy> get sets => [
    for (final set
        in _study.preferences.collection(collection.id).setsFor(collection))
      set.copyWith(
        words: set.words.where((id) => !_trashed.contains(id)).toList(),
      ),
  ];

  SetCopy? get current =>
      sets.where((set) => set.id == widget.setId).firstOrNull;

  List<String> shownIn(SetCopy set) => {
    ..._order,
    ...set.words,
  }.where((id) => set.words.contains(id) || _removed.contains(id)).toList();

  Future<void> save(
    Future<void> Function() change, {
    bool mayCloseSet = false,
  }) async {
    if (saving) return;
    setState(() => saving = true);
    var saved = false;
    try {
      await change();
      saved = true;
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not save changes. Try again.')),
        );
      }
    } finally {
      if (mounted) {
        if (saved && mayCloseSet && current == null) {
          _closing = true;
          Navigator.pop(context);
        } else {
          setState(() => saving = false);
        }
      }
    }
  }

  Future<void> addWord([CapturedWord? template]) async {
    final entry = await showAddWordDialog(
      context,
      template: template,
      existing: {
        for (final word in collection.words)
          if (!_trashed.contains(word.identity)) word.word,
      },
    );
    if (entry == null || !mounted) return;
    await save(() async {
      final word = collection.newWord(entry.$1, entry.$2, DateTime.now());
      await _study.words.addToSet(
        collection,
        widget.setId,
        word,
        mustBeNew: template != null,
      );
      _trashed.remove(word.identity);
      collection = collection.withSetEntry(word);
    });
  }

  Future<void> merge() async {
    final currentIds = collection.words.map((w) => w.identity).toSet();
    final selected = await chooseSetsToMerge(
      context,
      sets,
      widget.setId,
      currentIds,
    );
    if (selected == null || !mounted) return;
    await save(
      () => _study.preferences.mergeSets(collection, widget.setId, selected),
    );
  }

  Future<void> remove(CapturedWord word) => save(() async {
    final shown = shownIn(current!);
    final options = _study.preferences.collection(collection.id);
    if (options.holdsElsewhere(collection, widget.setId, word.identity)) {
      await _study.preferences.removeSetWord(
        collection,
        widget.setId,
        word.identity,
      );
    } else {
      await _study.words.trash(word);
      _trashed.add(word.identity);
    }
    _order = shown;
    _removed.add(word.identity);
  });

  Future<void> restore(CapturedWord word) => save(() async {
    if (_trashed.contains(word.identity)) {
      await _study.words.restore(word);
      _trashed.remove(word.identity);
      _removed.remove(word.identity);
      return;
    }
    final set = current!;
    final index = shownIn(set)
        .takeWhile((id) => id != word.identity)
        .where(set.words.contains)
        .length;
    await _study.preferences.restoreSetWord(
      collection,
      widget.setId,
      word.identity,
      index,
    );
    _removed.remove(word.identity);
  });

  @override
  Widget build(BuildContext context) {
    final set = current;
    if (set == null) {
      if (_closing) return const Scaffold();
      return Scaffold(
        appBar: AppBar(),
        body: const SessionMessage(
          title: 'This set is gone',
          message: 'It was changed or deleted elsewhere. Go back to your sets.',
        ),
      );
    }
    final count = collection.select(set.words).length;
    final words = collection.select(shownIn(set));
    const horizontalInset = 16.0;
    return Scaffold(
      appBar: AppBar(
        centerTitle: false,
        title: Text(set.title, maxLines: 1, overflow: TextOverflow.ellipsis),
        actionsPadding: const EdgeInsetsDirectional.only(end: horizontalInset),
        actions: [
          if (saving)
            const SizedBox.square(
              dimension: 24,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          else
            SetOptionsMenu(
              set: set,
              collection: collection,
              save: (change) => save(change, mayCloseSet: true),
              onMerge: sets.length > 1 ? merge : null,
            ),
        ],
      ),
      body: AbsorbPointer(
        absorbing: saving,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            horizontalInset,
            20,
            horizontalInset,
            24,
          ),
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    '${collection.title} · ${counted(count, 'word')}',
                    style: TextStyle(color: paperInk(context, slate)),
                  ),
                ),
                const SizedBox(width: 12),
                FilledButton.icon(
                  onPressed: addWord,
                  icon: const Icon(Icons.add, size: 18),
                  label: const Text('Add word'),
                ),
              ],
            ),
            if (words.isNotEmpty) ...[
              const SizedBox(height: 14),
              SetWordTable(words: words, row: (word) => _row(set, word)),
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _saveTranslation(CapturedWord word, String translation) async {
    await _study.words.setTranslation(word, translation);
    if (!mounted) return;
    setState(
      () => collection = collection.withWord(
        word.withManualTranslation(translation),
      ),
    );
  }

  Widget _row(SetCopy set, CapturedWord word) {
    if (!set.words.contains(word.identity)) {
      return RemovedWordRow(
        key: ValueKey('removed-${word.identity}'),
        word: word,
        onUndo: () => restore(word),
      );
    }
    return SetWordRow(
      key: ValueKey(word.identity),
      word: word,
      onDuplicate: () => addWord(word),
      onRemove: () => remove(word),
      onSave: (translation) => _saveTranslation(word, translation),
    );
  }
}
