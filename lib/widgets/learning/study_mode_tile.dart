import 'package:flutter/material.dart';

import '../../screens/study_launcher.dart';
import '../../theme/app_theme.dart';
import '../../theme/eink_theme.dart';
import 'learning_mode_art.dart';

class StudyModeTile extends StatelessWidget {
  const StudyModeTile({
    super.key,
    required this.mode,
    required this.onTap,
    this.landscape = false,
  });
  final StudyMode mode;
  final VoidCallback onTap;
  final bool landscape;

  @override
  Widget build(BuildContext context) {
    final art = Container(
      alignment: Alignment.center,
      height: landscape
          ? 82
          : isEink(context)
          ? 104
          : 150,
      width: landscape ? 88 : double.infinity,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: isEink(context) ? Colors.black : rule),
        color: isEink(context)
            ? Colors.white
            : switch (mode) {
                StudyMode.typing => const Color(0xFFE3EBDF),
                StudyMode.flashcards => const Color(0xFFF2E8D5),
                StudyMode.quiz => const Color(0xFFE3EBEF),
              },
      ),
      padding: EdgeInsets.all(landscape ? 12 : 18),
      child: FittedBox(child: LearningModeArt(mode: mode)),
    );
    final copy = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          mode.label,
          style: TextStyle(
            fontFamily: bookFont,
            fontSize: landscape ? 22 : 25,
            height: 1.2,
          ),
        ),
        const SizedBox(height: 4),
        Text(switch (mode) {
          StudyMode.typing => 'Recall the original word.',
          StudyMode.flashcards => 'Flip to see the meaning.',
          StudyMode.quiz => 'Pick the right translation.',
        }, style: TextStyle(color: paperInk(context, slate), height: 1.3)),
      ],
    );
    return Semantics(
      button: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: landscape
            ? Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(
                  children: [
                    art,
                    const SizedBox(width: 14),
                    Expanded(child: copy),
                  ],
                ),
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [art, const SizedBox(height: 12), copy],
              ),
      ),
    );
  }
}
