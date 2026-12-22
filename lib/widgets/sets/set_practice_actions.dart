import 'package:material_ui/material_ui.dart';

import '../../data/captured_word.dart';
import '../../data/study_mode.dart';
import '../app_popup_menu.dart';
import '../learning/study_mode_button.dart';

class SetPracticeActions extends StatelessWidget {
  const SetPracticeActions({
    super.key,
    required this.words,
    required this.all,
    required this.onPractise,
  });

  final List<CapturedWord> words;
  final List<CapturedWord> all;
  final ValueChanged<StudyMode> onPractise;

  static const Map<StudyMode, IconData> _icons = {
    StudyMode.typing: Icons.keyboard_outlined,
    StudyMode.flashcards: Icons.style_outlined,
    StudyMode.quiz: Icons.quiz_outlined,
  };

  @override
  Widget build(BuildContext context) {
    final ready = words.where((word) => word.hasTranslation).toList();
    if (ready.isEmpty) return const SizedBox.shrink();
    final scale = MediaQuery.textScalerOf(context).scale(1);
    if (MediaQuery.sizeOf(context).width < 560 * scale) {
      return AppPopupMenu(
        tooltip: 'Practise this set',
        heading: 'PRACTISE',
        icon: Icons.play_arrow_outlined,
        actions: [
          for (final mode in StudyMode.values)
            AppMenuAction(
              icon: _icons[mode]!,
              label: mode.label,
              onPressed: mode.whyUnavailable(ready, all) == null
                  ? () => onPractise(mode)
                  : null,
            ),
        ],
      );
    }
    return Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 4,
      children: [
        for (final mode in StudyMode.values)
          StudyModeButton(
            mode: mode,
            unavailable: mode.whyUnavailable(ready, all),
            width: null,
            onPressed: () => onPractise(mode),
          ),
      ],
    );
  }
}
