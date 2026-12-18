import 'package:material_ui/material_ui.dart';

import '../services/study_preferences.dart';
import 'setting_switch.dart';

class ContextSettings extends StatelessWidget {
  const ContextSettings({super.key, required this.preferences});

  final StudyPreferences preferences;

  @override
  Widget build(BuildContext context) => SettingSwitch(
    icon: Icons.quiz_outlined,
    title: 'Quiz in context',
    subtitle: preferences.quizInContext
        ? 'Word in a sentence.'
        : 'Single word only.',
    value: preferences.quizInContext,
    save: preferences.setQuizInContext,
  );
}
