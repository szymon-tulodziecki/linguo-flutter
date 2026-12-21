import 'package:material_ui/material_ui.dart';

import 'set_language_dialog.dart';
import '../../data/collection_options.dart';
import '../../data/learning_path.dart';
import '../../data/word_collection.dart';
import '../../services/study.dart';
import '../../services/study_preferences.dart';
import '../../screens/study_launcher.dart';
import '../app_popup_menu.dart';
import 'set_stage_action.dart';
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

  Future<void> _markLearned(Study study) => save(
    () => study.preferences.markSetLearned(
      collection,
      set.id,
      study.account.words,
    ),
  );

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
    final study = StudyScope.of(context);
    await save(
      () =>
          study.preferences.deleteSet(collection, set.id, study.account.words),
    );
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
  Widget build(BuildContext context) {
    final study = StudyScope.of(context);
    return ListenableBuilder(
      listenable: study.words.revision,
      builder: (context, _) {
        final path = study.preferences.path(study.account.words);
        final item =
            path.find((collection: collection.id, set: set.id)) ??
            PathSet(collection, set, collection.select(set.words));
        return _menu(context, study, item, path.stageOf(item));
      },
    );
  }

  Widget _menu(
    BuildContext context,
    Study study,
    PathSet item,
    SetStage stage,
  ) => AppPopupMenu(
    tooltip: 'Set options',
    heading: 'SET OPTIONS',
    icon: Icons.settings_outlined,
    note: item.canBeLearned && !item.canBeMarkedLearned
        ? markLearnedRule
        : null,
    actions: [
      AppMenuAction(
        icon: Icons.edit_outlined,
        label: 'Rename set',
        onPressed: () => rename(context),
      ),
      if (item.isTranslated)
        AppMenuAction(
          icon: Icons.play_arrow_outlined,
          label: 'Practise this set',
          onPressed: () => launchPlan(context, item.words, title: set.title),
        ),
      if (item.isTranslated && stage != SetStage.current)
        AppMenuAction(
          icon: Icons.school_outlined,
          label: set.learned ? 'Learn again' : 'Switch to this set',
          onPressed: () => save(
            () =>
                StudyScope.of(context).preferences.learnSet(collection, set.id),
          ),
        ),
      if (item.canBeLearned)
        AppMenuAction(
          icon: Icons.check_rounded,
          label: 'Mark as learned',
          onPressed: item.canBeMarkedLearned ? () => _markLearned(study) : null,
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
