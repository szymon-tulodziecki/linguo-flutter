import 'package:flutter/material.dart';

import '../services/study_preferences.dart';

class CompactSetting extends StatelessWidget {
  const CompactSetting({super.key, required this.preferences});
  final StudyPreferences preferences;

  @override
  Widget build(BuildContext context) => SwitchListTile.adaptive(
    contentPadding: EdgeInsets.zero,
    secondary: const Icon(Icons.density_small),
    title: const Text('Compact interface'),
    subtitle: const Text(
      'Smaller headings, controls and artwork. '
      'Book text and system display settings stay unchanged.',
    ),
    value: preferences.compactInterface,
    onChanged: (value) async {
      try {
        await preferences.setCompactInterface(value);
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
