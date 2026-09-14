import 'package:flutter/material.dart';

import '../services/study_preferences.dart';
import '../theme/app_theme.dart';
import '../theme/eink_theme.dart';
import '../theme/app_artwork.dart';
import '../widgets/language_picker.dart';
import '../widgets/eink_setting.dart';
import '../widgets/compact_setting.dart';
import '../widgets/learning/card_design.dart';

class ProfileSettingsScreen extends StatelessWidget {
  const ProfileSettingsScreen({super.key, this.preferences});
  final StudyPreferences? preferences;
  StudyPreferences get _preferences => preferences ?? studyPreferences;
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Profile & preferences')),
    body: ListenableBuilder(
      listenable: _preferences,
      builder: (context, _) => ListView(
        padding: const EdgeInsets.all(24),
        children: [
          const Text(
            'Make it feel like yours.',
            style: TextStyle(fontFamily: bookFont, fontSize: 28),
          ),
          const SizedBox(height: 24),
          EinkSetting(preferences: _preferences),
          CompactSetting(preferences: _preferences),
          const Divider(height: 32),
          SwitchListTile.adaptive(
            contentPadding: EdgeInsets.zero,
            title: const Text('Retype after a mistake'),
            subtitle: const Text(
              'Copy the correction before continuing. The word still returns later for a real recall check.',
            ),
            value: _preferences.retypeMistakes,
            onChanged: (value) async {
              try {
                await _preferences.setRetypeMistakes(value);
              } catch (_) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Could not save preferences. Try again.'),
                    ),
                  );
                }
              }
            },
          ),
          const Text(
            'Flashcard design',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          const Text(
            'Used for all your decks. Saved on this device.',
            style: TextStyle(color: slate),
          ),
          const SizedBox(height: 20),
          for (final design in CardDesign.values)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Card(
                child: ListTile(
                contentPadding: const EdgeInsets.all(16),
                leading: ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: Image.asset(
                    appArtwork(context, design.asset),
                    width: 40,
                    height: 60,
                    fit: BoxFit.cover,
                    cacheWidth: 160,
                  ),
                ),
                title: Text(design.label),
                trailing: Icon(
                  _preferences.cardDesign == design.name
                      ? Icons.radio_button_checked
                      : Icons.radio_button_off,
                  color: paperInk(context, coral),
                ),
                onTap: () async {
                  try {
                    await _preferences.setDesign(design.name);
                  } catch (_) {
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'Could not save preferences. Try again.',
                          ),
                        ),
                      );
                    }
                  }
                },
                ),
              ),
            ),
          const SizedBox(height: 24),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.translate),
            title: const Text('Translation languages'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => showLanguagePicker(context),
          ),
        ],
      ),
    ),
  );
}
