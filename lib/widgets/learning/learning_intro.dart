import 'package:flutter/material.dart';

import '../../screens/study_launcher.dart';
import '../../theme/app_theme.dart';
import '../../theme/compact_theme.dart';
import '../../theme/eink_theme.dart';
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
          padding: EdgeInsets.all(roomy(context, 16.0, 26.0)),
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
                    style: TextStyle(
                      fontFamily: bookFont,
                      fontSize: roomy(context, 23.0, 30.0),
                      height: 1.2,
                      color: ink,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    isEink(context)
                        ? switch (mode) {
                            StudyMode.typing =>
                              'Type the translation. Missed words return.',
                            StudyMode.flashcards =>
                              'Tap to turn. Browse at your own pace.',
                            StudyMode.quiz =>
                              'Choose the matching translation.',
                          }
                        : switch (mode) {
                            StudyMode.typing => 'See a word. Type its translation. Missed words return until every answer is right.',
                            StudyMode.flashcards => 'Tap to turn a card. Swipe left or right through the whole set, at your own pace.',
                            StudyMode.quiz => 'Pick the matching translation from words in the same book and language pair.',
                          },
                    style: TextStyle(
                      color: slate,
                      fontSize: isEink(context) ? 13 : null,
                      height: isEink(context) ? 1.4 : 1.5,
                    ),
                  ),
                ],
              );
              final art = SizedBox(
                width: roomy(context, 70.0, 140.0),
                height: roomy(context, 66.0, 130.0),
                child: FittedBox(child: LearningModeArt(mode: mode)),
              );
              if (constraints.maxWidth < roomy(context, 300.0, 420.0)) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Align(
                      alignment: Alignment.centerRight,
                      child: SizedBox(
                        height: roomy(context, 48.0, 92.0),
                        child: FittedBox(child: art),
                      ),
                    ),
                    const SizedBox(height: 12),
                    copy,
                  ],
                );
              }
              return Row(
                children: [
                  Expanded(child: copy),
                  SizedBox(width: roomy(context, 16.0, 32.0)),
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
