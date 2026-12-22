import 'package:material_ui/material_ui.dart';

import '../data/study_plan.dart';
import '../data/study_rhythm.dart';
import '../services/study_preferences.dart';
import 'save_setting.dart';

class StudyRhythmSettings extends StatelessWidget {
  const StudyRhythmSettings({super.key, required this.preferences});

  final StudyPreferences preferences;

  static String _days(int every) =>
      every == 1 ? 'Every day' : 'Every $every days';

  Future<void> _choose(
    BuildContext context, {
    required String title,
    required List<int> choices,
    required int current,
    required String Function(int) label,
    required StudyRhythm Function(int) rhythm,
  }) async {
    final chosen = await showDialog<int>(
      context: context,
      builder: (context) => SimpleDialog(
        title: Text(title),
        children: [
          for (final choice in choices)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context, choice),
              child: Row(
                children: [
                  Expanded(child: Text(label(choice))),
                  if (choice == current) const Icon(Icons.check),
                ],
              ),
            ),
        ],
      ),
    );
    if (chosen == null || chosen == current || !context.mounted) return;
    await saveSetting(context, () => preferences.setRhythm(rhythm(chosen)));
  }

  @override
  Widget build(BuildContext context) {
    final current = preferences.rhythm;
    return Column(
      children: [
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.event_repeat_outlined),
          title: const Text('Practice sessions'),
          subtitle: Text(_days(current.every)),
          onTap: () => _choose(
            context,
            title: 'Practice sessions',
            choices: StudyRhythm.everyChoices,
            current: current.every,
            label: _days,
            rhythm: (every) =>
                StudyRhythm(every: every, newWords: current.newWords),
          ),
        ),
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.fiber_new_outlined),
          title: const Text('New words per session'),
          subtitle: Text(
            '${current.newWords}. Reviews come first, up to '
            '${StudyPlan.sessionLimit} words together.',
          ),
          onTap: () => _choose(
            context,
            title: 'New words per session',
            choices: StudyRhythm.newWordChoices,
            current: current.newWords,
            label: (count) => '$count words',
            rhythm: (count) =>
                StudyRhythm(every: current.every, newWords: count),
          ),
        ),
      ],
    );
  }
}
