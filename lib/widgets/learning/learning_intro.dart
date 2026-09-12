import 'package:flutter/material.dart';

import '../../screens/study_launcher.dart';
import '../../theme/app_theme.dart';
import 'learning_mode_art.dart';

class LearningIntro extends StatelessWidget {
  const LearningIntro({super.key, required this.mode});
  final StudyMode mode;

  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(
      color: switch (mode) {
        StudyMode.typing => const Color(0xFFF0E8D8),
        StudyMode.flashcards => const Color(0xFFE7EBDD),
        StudyMode.quiz => const Color(0xFFF1E4DD),
      },
      borderRadius: BorderRadius.circular(20),
    ),
    clipBehavior: Clip.antiAlias,
    child: Stack(
      children: [
        Padding(
          padding: const EdgeInsets.all(24),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final copy = Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    switch (mode) {
                      StudyMode.typing => 'Make the word yours.',
                      StudyMode.flashcards => 'A deck from your pages.',
                      StudyMode.quiz => 'Find the right meaning.',
                    },
                    style: const TextStyle(
                      fontFamily: bookFont,
                      fontSize: 27,
                      height: 1.2,
                      color: ink,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(switch (mode) {
                    StudyMode.typing => 'See a word. Type its translation. Missed words return until every answer is right.',
                    StudyMode.flashcards => 'Tap to turn a card. Swipe left or right through the whole set, at your own pace.',
                    StudyMode.quiz => 'Pick the matching translation from words in the same book and language pair.',
                  }, style: TextStyle(color: slate, height: 1.5)),
                ],
              );
              final art = LearningModeArt(mode: mode);
              if (constraints.maxWidth < 420) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Align(
                      alignment: Alignment.centerRight,
                      child: SizedBox(height: 92, child: FittedBox(child: art)),
                    ),
                    const SizedBox(height: 12),
                    copy,
                  ],
                );
              }
              return Row(
                children: [
                  Expanded(child: copy),
                  const SizedBox(width: 32),
                  art,
                ],
              );
            },
          ),
        ),
      ],
    ),
  );
}
