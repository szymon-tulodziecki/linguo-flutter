import 'package:material_ui/material_ui.dart';

import '../services/study_preferences.dart';

class ContextSettings extends StatelessWidget {
  const ContextSettings({super.key, required this.preferences});

  final StudyPreferences preferences;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      _ContextSwitch(
        icon: Icons.quiz_outlined,
        title: 'Quiz in context',
        value: preferences.quizInContext,
        save: preferences.setQuizInContext,
      ),
      _ContextSwitch(
        icon: Icons.short_text,
        title: 'Typing in context',
        value: preferences.typingInContext,
        save: preferences.setTypingInContext,
      ),
    ],
  );
}

class _ContextSwitch extends StatelessWidget {
  const _ContextSwitch({
    required this.icon,
    required this.title,
    required this.value,
    required this.save,
  });

  final IconData icon;
  final String title;
  final bool value;
  final Future<void> Function(bool) save;

  @override
  Widget build(BuildContext context) => SwitchListTile.adaptive(
    contentPadding: EdgeInsets.zero,
    secondary: Icon(icon),
    title: Text(title),
    subtitle: Text(value ? 'Word in a sentence.' : 'Single word only.'),
    value: value,
    onChanged: (value) async {
      try {
        await save(value);
      } catch (_) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Could not save. Try again.')),
          );
        }
      }
    },
  );
}
