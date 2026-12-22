import 'package:material_ui/material_ui.dart';

import '../app/app_info.dart';
import '../services/language_settings.dart';
import '../services/study_preferences.dart';
import '../services/study_reminders.dart';
import '../theme/app_artwork.dart';
import '../theme/app_theme.dart';
import '../theme/eink_theme.dart';
import '../widgets/compact_setting.dart';
import '../widgets/context_settings.dart';
import '../widgets/eink_setting.dart';
import '../widgets/language_picker.dart';
import '../widgets/learning/card_design.dart';
import '../widgets/review_algorithm_setting.dart';
import '../widgets/setting_switch.dart';
import '../widgets/reminder_time_setting.dart';
import '../widgets/study_rhythm_settings.dart';
import '../widgets/words_per_set_setting.dart';
import '../app/study_scope.dart';

class ProfileSettingsScreen extends StatelessWidget {
  const ProfileSettingsScreen({super.key, this.preferences});

  final StudyPreferences? preferences;

  @override
  Widget build(BuildContext context) =>
      _build(context, preferences ?? StudyScope.of(context).preferences);

  Widget _build(BuildContext context, StudyPreferences settings) => Scaffold(
    appBar: AppBar(title: const Text('Settings')),
    body: ListenableBuilder(
      listenable: settings,
      builder: (context, _) => LayoutBuilder(
        builder: (context, constraints) {
          final reading = _SettingsSection(
            label: 'READING',
            title: 'Display',
            child: Column(
              children: [
                EinkSetting(preferences: settings),
                const Divider(),
                CompactSetting(preferences: settings),
              ],
            ),
          );
          final practice = _SettingsSection(
            label: 'PRACTICE',
            title: 'Answers',
            child: Column(
              children: [
                ContextSettings(preferences: settings),
                const Divider(),
                SettingSwitch(
                  icon: Icons.keyboard_alt_outlined,
                  title: 'Retype corrections',
                  subtitle: 'After a wrong answer.',
                  value: settings.retypeMistakes,
                  save: settings.setRetypeMistakes,
                ),
                const Divider(),
                ReviewAlgorithmSetting(preferences: settings),
                const Divider(),
                StudyRhythmSettings(preferences: settings),
                WordsPerSetSetting(preferences: settings),
                if (StudyReminders.supported) ...[
                  const Divider(),
                  ReminderTimeSetting(preferences: settings),
                ],
              ],
            ),
          );
          final cards = _SettingsSection(
            label: 'CARDS',
            title: 'Card design',
            child: _CardDesignPicker(preferences: settings),
          );
          final language = _SettingsSection(
            label: 'LANGUAGE',
            title: 'Language & licenses',
            child: Column(
              children: [
                ListenableBuilder(
                  listenable: StudyScope.of(context).preferences,
                  builder: (context, _) => _LinkSetting(
                    icon: Icons.translate,
                    label: 'Native language',
                    detail:
                        '${languageLabel(StudyScope.of(context).preferences.targetLanguage)}. $nativeLanguageHelp',
                    onTap: () => showLanguagePicker(context),
                  ),
                ),
                const Divider(),
                _LinkSetting(
                  icon: Icons.description_outlined,
                  label: 'Open-source licenses',
                  onTap: () => showLicensePage(
                    context: context,
                    applicationName: appName,
                    applicationVersion: appVersion,
                  ),
                ),
              ],
            ),
          );
          final wide = constraints.maxWidth >= 760;
          return SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(wide ? 32 : 20, 8, wide ? 32 : 20, 40),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 980),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const _SettingsMasthead(),
                    const SizedBox(height: 20),
                    _SettingsCluster(
                      wide: wide,
                      reading: reading,
                      practice: practice,
                      cards: cards,
                      language: language,
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    ),
  );
}

class _SettingsCluster extends StatelessWidget {
  const _SettingsCluster({
    required this.wide,
    required this.reading,
    required this.practice,
    required this.cards,
    required this.language,
  });

  final bool wide;
  final Widget reading;
  final Widget practice;
  final Widget cards;
  final Widget language;

  @override
  Widget build(BuildContext context) => Material(
    key: const Key('settings-cluster'),
    color: isEink(context) ? Colors.white : glassFill,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(20),
      side: BorderSide(color: isEink(context) ? Colors.black : rule),
    ),
    clipBehavior: Clip.antiAlias,
    child: wide
        ? Table(
            border: TableBorder(
              horizontalInside: BorderSide(
                color: isEink(context) ? Colors.black : rule,
              ),
              verticalInside: BorderSide(
                color: isEink(context) ? Colors.black : rule,
              ),
            ),
            children: [
              TableRow(children: [reading, cards]),
              TableRow(children: [practice, language]),
            ],
          )
        : Column(
            children: [
              reading,
              const Divider(),
              practice,
              const Divider(),
              cards,
              const Divider(),
              language,
            ],
          ),
  );
}

class _SettingsMasthead extends StatelessWidget {
  const _SettingsMasthead();

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.fromLTRB(24, 22, 24, 24),
    decoration: BoxDecoration(
      color: isEink(context) ? Colors.white : const Color(0xFFE7EDE4),
      borderRadius: BorderRadius.circular(22),
      border: Border.all(color: isEink(context) ? Colors.black : rule),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'PERSONAL SPACE',
          style: TextStyle(
            fontFamily: 'IBMPlexMono',
            fontSize: 10,
            fontWeight: FontWeight.w700,
            letterSpacing: 1.8,
            color: paperInk(context, teal),
          ),
        ),
        const SizedBox(height: 10),
        Text(
          'Make Linguo yours.',
          style: TextStyle(
            fontFamily: bookFont,
            fontSize: 30,
            height: 1.15,
            color: paperInk(context, ink),
          ),
        ),
      ],
    ),
  );
}

class _SettingsSection extends StatelessWidget {
  const _SettingsSection({
    required this.label,
    required this.title,
    required this.child,
  });

  final String label;
  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) => Material(
    color: isEink(context) ? Colors.white : glassFill,
    child: Padding(
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 12),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            label,
            style: TextStyle(
              fontFamily: 'IBMPlexMono',
              fontSize: 9,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.5,
              color: paperInk(context, coral),
            ),
          ),
          const SizedBox(height: 5),
          Text(
            title,
            style: TextStyle(
              fontFamily: bookFont,
              fontSize: 22,
              color: paperInk(context, ink),
            ),
          ),
          const SizedBox(height: 10),
          child,
        ],
      ),
    ),
  );
}

class _CardDesignPicker extends StatelessWidget {
  const _CardDesignPicker({required this.preferences});

  final StudyPreferences preferences;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      for (var index = 0; index < CardDesign.values.length; index++) ...[
        if (index > 0) const SizedBox(width: 10),
        Expanded(
          child: _DesignChoice(
            design: CardDesign.values[index],
            selected: preferences.cardDesign == CardDesign.values[index].name,
            onTap: () => _select(context, CardDesign.values[index]),
          ),
        ),
      ],
    ],
  );

  Future<void> _select(BuildContext context, CardDesign design) async {
    try {
      await preferences.setDesign(design.name);
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not save. Try again.')),
        );
      }
    }
  }
}

class _DesignChoice extends StatelessWidget {
  const _DesignChoice({
    required this.design,
    required this.selected,
    required this.onTap,
  });

  final CardDesign design;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: selected && !isEink(context)
        ? const Color(0xFFE7EDE4)
        : Colors.transparent,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(14),
      side: BorderSide(
        color: isEink(context)
            ? Colors.black
            : selected
            ? coral
            : rule,
        width: selected ? 1.5 : 1,
      ),
    ),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(7),
              child: Image.asset(
                appArtwork(context, design.asset),
                width: 54,
                height: 78,
                fit: BoxFit.cover,
                cacheWidth: 162,
              ),
            ),
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Flexible(
                  child: Text(
                    design.label,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
                if (selected) ...[
                  const SizedBox(width: 5),
                  Icon(
                    Icons.check_circle,
                    size: 17,
                    color: paperInk(context, coral),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    ),
  );
}

class _LinkSetting extends StatelessWidget {
  const _LinkSetting({
    required this.icon,
    required this.label,
    required this.onTap,
    this.detail,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final String? detail;

  @override
  Widget build(BuildContext context) => Material(
    color: Colors.transparent,
    child: InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Row(
          children: [
            Icon(icon),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  if (detail != null)
                    Text(
                      detail!,
                      style: TextStyle(
                        fontSize: 13,
                        color: paperInk(context, slate),
                      ),
                    ),
                ],
              ),
            ),
            const Icon(Icons.arrow_forward_rounded, size: 19),
          ],
        ),
      ),
    ),
  );
}
