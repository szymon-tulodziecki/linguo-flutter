import 'package:material_ui/material_ui.dart';

import 'set_language_dialog.dart';
import '../../data/collection_options.dart';
import '../../data/trash.dart';
import '../../data/word_collection.dart';
import '../../services/study_preferences.dart';
import '../../utils/plural.dart';
import '../app_popup_menu.dart';
import '../../app/study_scope.dart';

class SetOptionsMenu extends StatelessWidget {
  const SetOptionsMenu({
    super.key,
    required this.set,
    required this.collection,
    required this.save,
    required this.onMerge,
  });
  final SetCopy set;
  final WordCollection collection;
  final Future<void> Function(Future<void> Function()) save;
  final VoidCallback? onMerge;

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
      await save(
        () =>
            StudyScope.of(context).preferences
                .renameSet(collection, set.id, result),
      );
    }
  }

  Future<void> delete(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Delete “${set.title}”?'),
        content: Text(
          'Its ${counted(collection.select(set.words).length, 'word')} stay '
          'in Words. Scheduled stops practising those that no other set '
          'holds. You can restore the set for $trashDays days from the '
          'trash in Sets.',
        ),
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
    final study = StudyScope.of(context);
    await save(() => study.preferences.deleteSet(collection, set.id));
  }

  Future<void> changeLanguage(BuildContext context) async {
    final change = await chooseSetLanguage(context, collection.words.first);
    if (change == null || !context.mounted) return;
    await save(
      () => StudyScope.of(context).words.translateSet(
        collection,
        set,
        change.target,
        duplicate: change.newSet,
      ),
    );
  }

  @override
  Widget build(BuildContext context) => AppPopupMenu(
    tooltip: 'Set options',
    heading: 'SET OPTIONS',
    icon: Icons.settings_outlined,
    actions: [
      AppMenuAction(
        icon: Icons.edit_outlined,
        label: 'Rename set',
        onPressed: () => rename(context),
      ),
      AppMenuAction(
        icon: Icons.copy_outlined,
        label: 'Duplicate set',
        onPressed: () => save(
          () =>
              StudyScope.of(context).preferences.duplicateSet(collection, set),
        ),
      ),
      if (set.words.isNotEmpty)
        AppMenuAction(
          icon: Icons.translate_rounded,
          label: 'Change language…',
          onPressed: () => changeLanguage(context),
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
