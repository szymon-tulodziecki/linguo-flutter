import 'package:material_ui/material_ui.dart';

import '../app/study_scope.dart';
import '../data/trash.dart';
import '../services/study.dart';
import '../services/study_preferences.dart';
import '../theme/app_theme.dart';
import '../theme/eink_theme.dart';
import '../widgets/adaptive_paged_body.dart';
import '../widgets/learning/session_message.dart';

class TrashScreen extends StatefulWidget {
  const TrashScreen({super.key});

  @override
  State<TrashScreen> createState() => _TrashScreenState();
}

class _TrashScreenState extends State<TrashScreen> {
  late final Study _study = StudyScope.of(context);
  late final Listenable _changes = Listenable.merge([
    _study.words.revision,
    _study.preferences,
  ]);
  bool _saving = false;

  Future<void> _restore(TrashItem item) async {
    if (_saving) return;
    setState(() => _saving = true);
    try {
      await switch (item) {
        TrashedSet(:final collection, :final set) =>
          _study.preferences.restoreSet(collection, set.id),
        TrashedWord(:final word) => _study.words.restore(word),
      };
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not restore. Try again.')),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Trash')),
    body: ListenableBuilder(
      listenable: _changes,
      builder: (context, _) {
        final now = DateTime.now();
        final items = trashOf(
          words: _study.account.words,
          removedWords: _study.account.removedWords,
          removedSets: _study.preferences.removedSets,
          now: now,
        );
        if (items.isEmpty) {
          return const SessionMessage(
            icon: Icons.delete_outline,
            title: 'The trash is empty',
            message:
                'Deleted sets and words wait here for $trashDays days before '
                'they are gone for good.',
          );
        }
        final scale = MediaQuery.textScalerOf(context).scale(1);
        return AdaptivePagedBody(
          itemExtent: 40 + 44 * scale,
          header: [
            Text(
              'Kept for $trashDays days, then deleted for good.',
              style: TextStyle(color: paperInk(context, slate)),
            ),
            const SizedBox(height: 8),
          ],
          items: [for (final item in items) _row(item, now)],
        );
      },
    ),
  );

  Widget _row(TrashItem item, DateTime now) => ListTile(
    contentPadding: EdgeInsets.zero,
    title: Text(item.title, maxLines: 1, overflow: TextOverflow.ellipsis),
    subtitle: Text(
      item.detail(now),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    ),
    trailing: TextButton(
      onPressed: _saving ? null : () => _restore(item),
      child: const Text('Restore'),
    ),
  );
}
