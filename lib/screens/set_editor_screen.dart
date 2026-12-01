import 'package:flutter/material.dart';

import '../data/captured_word.dart';
import '../data/collection_options.dart';
import '../data/word_collection.dart';
import '../services/study_preferences.dart';
import '../services/word_service.dart';
import '../utils/word_text.dart';
import '../widgets/app_popup_menu.dart';
import '../widgets/sets/set_edit_dialogs.dart';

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
  late WordCollection collection = widget.collection;
  bool saving = false;
  List<SetCopy> get sets =>
      studyPreferences.collection(collection.id).setsFor(collection);

  Future<void> save(Future<void> Function() change) async {
    if (saving) return;
    setState(() => saving = true);
    try {
      await change();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not save changes. Try again.')),
        );
      }
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  Future<void> editWord([CapturedWord? existing]) async {
    final entry = await showWordEditor(context, existing);
    if (entry == null || !mounted) return;
    await save(() async {
      final source = collection.words.first;
      final now = DateTime.now();
      final word =
          existing ??
          CapturedWord(
            word: WordText.normalize(entry.$1),
            translation: entry.$2,
            sentence: '',
            bookId: source.bookId,
            bookTitle: source.bookTitle,
            sourceLanguage: source.sourceLanguage,
            targetLanguage: source.targetLanguage,
            addedAt: now,
            due: now,
          );
      final previous = collection.words
          .where((w) => w.identity == word.identity)
          .firstOrNull;
      if (existing == null) {
        await studyPreferences.editSets(
          collection,
          (sets) => [
            for (final set in sets)
              if (set.id == widget.setId)
                SetCopy(
                  id: set.id,
                  title: set.title,
                  words: {...set.words, word.identity}.toList(),
                )
              else
                set,
          ],
        );
      }
      final added = previous == null && await WordService.add(word);
      if (!added) await WordService.setTranslation(word, entry.$2);
      collection = WordCollection(
        id: collection.id,
        title: collection.title,
        words: [
          for (final w in collection.words)
            if (w.identity != word.identity)
              w
            else
              w.copyWith(translation: entry.$2),
          if (previous == null) word,
        ],
      );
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
      () => studyPreferences.mergeSets(collection, widget.setId, selected),
    );
  }

  Future<void> remove(CapturedWord word) => save(
    () => studyPreferences.editSets(
      collection,
      (sets) => [
        for (final set in sets)
          if (set.id == widget.setId)
            SetCopy(
              id: set.id,
              title: set.title,
              words: set.words.where((id) => id != word.identity).toList(),
            )
          else
            set,
      ],
      detach: word.identity,
    ),
  );

  @override
  Widget build(BuildContext context) {
    final set = sets.firstWhere((s) => s.id == widget.setId);
    final byId = {for (final word in collection.words) word.identity: word};
    final words = set.words
        .map((id) => byId[id])
        .whereType<CapturedWord>()
        .toList();
    return Scaffold(
      appBar: AppBar(
        title: Text(set.title),
        actions: [
          AppPopupMenu(
            tooltip: 'Set settings',
            heading: 'SET SETTINGS',
            icon: Icons.tune_rounded,
            actions: [
              AppMenuAction(
                icon: Icons.copy_outlined,
                label: 'Duplicate set',
                onPressed: () => save(
                  () => studyPreferences.editSets(
                    collection,
                    (current) => [
                      ...current,
                      SetCopy(
                        id: DateTime.now().microsecondsSinceEpoch.toString(),
                        title: '${set.title} · copy',
                        words: [...set.words],
                      ),
                    ],
                  ),
                ),
              ),
              if (sets.length > 1)
                AppMenuAction(
                  icon: Icons.merge_rounded,
                  label: 'Merge sets',
                  onPressed: merge,
                ),
            ],
          ),
        ],
      ),
      body: AbsorbPointer(
        absorbing: saving,
        child: ListView(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          children: [
            Row(
              children: [
                Expanded(
                  child: Text('${collection.title} · ${words.length} words'),
                ),
                TextButton.icon(
                  onPressed: editWord,
                  icon: const Icon(Icons.add),
                  label: const Text('Add word'),
                ),
              ],
            ),
            for (final word in words)
              ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                title: Text(word.word),
                subtitle: Text(word.translation ?? 'Add translation'),
                onTap: () => editWord(word),
                trailing: AppPopupMenu(
                  tooltip: 'Options for ${word.word}',
                  heading: 'WORD',
                  icon: Icons.more_horiz,
                  actions: [
                    AppMenuAction(
                      icon: Icons.edit_outlined,
                      label: 'Edit translation',
                      onPressed: () => editWord(word),
                    ),
                    AppMenuAction(
                      icon: Icons.remove_circle_outline,
                      label: 'Remove from set',
                      onPressed: () => remove(word),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
