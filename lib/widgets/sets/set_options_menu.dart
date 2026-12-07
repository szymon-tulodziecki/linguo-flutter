import 'package:flutter/material.dart';

import '../../services/word_service.dart';
import 'set_language_dialog.dart';
import '../../data/collection_options.dart';
import '../../data/word_collection.dart';
import '../../services/study_preferences.dart';
import '../app_popup_menu.dart';
import '../../theme/eink_theme.dart';

class SetOptionsMenu extends StatelessWidget {
  const SetOptionsMenu({
    super.key,
    required this.set,
    required this.collection,
    required this.save,
    required this.onMerge,
    required this.onDeleted,
  });
  final SetCopy set;
  final WordCollection collection;
  final Future<void> Function(Future<void> Function()) save;
  final VoidCallback? onMerge;
  final VoidCallback onDeleted;

  Future<void> rename(BuildContext context) async {
    var name = set.title;
    final result = await showDialog<String>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, refresh) => AlertDialog(
          title: const Text('Rename set'),
          content: TextFormField(
            initialValue: set.title,
            autofocus: true,
            decoration: const InputDecoration(labelText: 'Set name'),
            onChanged: (v) => refresh(() => name = v.trim()),
            onFieldSubmitted: (_) {
              if (name.isNotEmpty) Navigator.pop(context, name);
            },
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: name.isEmpty
                  ? null
                  : () => Navigator.pop(context, name),
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
    if (result != null && context.mounted) {
      await save(() => studyPreferences.renameSet(collection, set.id, result));
    }
  }

  Future<void> delete(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Delete “${set.title}”?'),
        content: const Text('Words and review history stay in Vocabulary.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete set'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    await save(() async {
      await studyPreferences.deleteSet(collection, set.id);
      if (context.mounted) onDeleted();
    });
  }

  Future<void> chooseLanguage(
    BuildContext context, {
    required bool duplicate,
  }) async {
    final original = collection.words.first;
    final target = await chooseSetLanguage(
      context,
      original,
      duplicate: duplicate,
    );
    if (target == null || !context.mounted) return;
    await save(() async {
      if (target == original.targetLanguage) {
        await studyPreferences.editSets(
          collection,
          (sets) => [
            ...sets,
            SetCopy(
              id: DateTime.now().microsecondsSinceEpoch.toString(),
              title: '${set.title} · copy',
              words: [...set.words],
            ),
          ],
        );
        return;
      }
      await WordService.translateSet(
        collection,
        set,
        target,
        duplicate: duplicate,
      );
      if (!duplicate && context.mounted) onDeleted();
    });
  }

  @override
  Widget build(BuildContext context) => AppPopupMenu(
    tooltip: 'Set options',
    heading: 'SET OPTIONS',
    icon: Icons.tune_rounded,
    showLabel: !isEink(context),
    actions: [
      AppMenuAction(
        icon: Icons.edit_outlined,
        label: 'Rename set',
        onPressed: () => rename(context),
      ),
      AppMenuAction(
        icon: Icons.copy_outlined,
        label: 'Duplicate set',
        onPressed: () => chooseLanguage(context, duplicate: true),
      ),
      if (set.words.isNotEmpty)
        AppMenuAction(
          icon: Icons.translate_rounded,
          label: 'Translation language',
          onPressed: () => chooseLanguage(context, duplicate: false),
        ),
      if (onMerge != null)
        AppMenuAction(
          icon: Icons.merge_rounded,
          label: 'Merge sets',
          onPressed: onMerge,
        ),
      AppMenuAction(
        icon: Icons.delete_outline,
        label: 'Delete set',
        onPressed: () => delete(context),
      ),
    ],
  );
}
