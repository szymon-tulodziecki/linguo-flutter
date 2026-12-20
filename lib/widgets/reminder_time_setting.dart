import 'package:material_ui/material_ui.dart';

import '../services/study_preferences.dart';
import '../utils/day.dart';
import 'save_setting.dart';

class ReminderTimeSetting extends StatelessWidget {
  const ReminderTimeSetting({super.key, required this.preferences});

  final StudyPreferences preferences;

  Future<void> _choose(BuildContext context) async {
    final current = preferences.reminderTime;
    final chosen = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: current.hour, minute: current.minute),
    );
    if (chosen == null || !context.mounted) return;
    await saveSetting(
      context,
      () => preferences.setReminderTime((
        hour: chosen.hour,
        minute: chosen.minute,
      )),
    );
  }

  @override
  Widget build(BuildContext context) => ListTile(
    contentPadding: EdgeInsets.zero,
    leading: const Icon(Icons.notifications_outlined),
    title: const Text('Reminder time'),
    subtitle: Text(
      '${clockName(preferences.reminderTime)}, on days with words to practise.',
    ),
    onTap: () => _choose(context),
  );
}
