import 'package:flutter/material.dart';

import '../services/study_preferences.dart';

class EinkSetting extends StatelessWidget {
  const EinkSetting({super.key, required this.preferences});
  final StudyPreferences preferences;

  @override
  Widget build(BuildContext context) => SwitchListTile.adaptive(
    contentPadding: EdgeInsets.zero,
    secondary: const Icon(Icons.chrome_reader_mode_outlined),
    title: const Text('E-ink reader mode'),
    subtitle: const Text(
      'Black-and-white artwork, page buttons instead of long lists, and reduced motion. '
      'Saved on this device.',
    ),
    value: preferences.einkMode,
    onChanged: (value) async {
      try {
        await preferences.setEinkMode(value);
      } catch (_) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Could not save display preferences. Try again.'),
            ),
          );
        }
      }
    },
  );
}
