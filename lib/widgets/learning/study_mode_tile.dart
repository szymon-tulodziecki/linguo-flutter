import 'package:flutter/material.dart';

import '../../screens/study_launcher.dart';
import '../../theme/app_theme.dart';
import '../../theme/compact_theme.dart';
import '../../theme/eink_theme.dart';
import 'learning_mode_art.dart';

class StudyModeTile extends StatelessWidget {
  const StudyModeTile({super.key, required this.mode, required this.onTap});
  final StudyMode mode;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => ListTile(
    contentPadding: EdgeInsets.symmetric(
      horizontal: 4,
      vertical: roomy(context, 10.0, 18.0),
    ),
    leading: SizedBox.square(
      dimension: 42,
      child: FittedBox(child: LearningModeArt(mode: mode)),
    ),
    title: Text(
      mode.label,
      style: TextStyle(
        fontFamily: bookFont,
        fontSize: roomy(context, 23.0, 28.0),
      ),
    ),
    subtitle: Text(switch (mode) {
      StudyMode.typing => 'Type the word from its translation.',
      StudyMode.flashcards => 'Flip each card to reveal its meaning.',
      StudyMode.quiz => 'Choose the matching translation.',
    }),
    trailing: Icon(Icons.chevron_right, color: paperInk(context, teal)),
    onTap: onTap,
  );
}
