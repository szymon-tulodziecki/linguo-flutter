import 'package:flutter/material.dart';

import '../../screens/study_launcher.dart';
import '../../theme/app_theme.dart';
import 'card_design.dart';

class LearningIntro extends StatelessWidget {
  const LearningIntro({super.key, required this.mode});
  final StudyMode mode;

  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(
      color: coral,
      borderRadius: BorderRadius.circular(20),
    ),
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
                color: cream,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              switch (mode) {
                StudyMode.typing => 'See a word. Type its translation. Missed words return until every answer is right.',
                StudyMode.flashcards => 'Tap to turn a card. Swipe left or right through the whole set, at your own pace.',
                StudyMode.quiz => 'Pick the matching translation from words in the same book and language pair.',
              },
              style: TextStyle(
                color: cream.withValues(alpha: .85),
                height: 1.5,
              ),
            ),
          ],
        );
        final art = ExcludeSemantics(
          child: SizedBox(
            width: 116,
            height: 140,
            child: Stack(
              alignment: Alignment.center,
              children: [
                for (var i = 0; i < 2; i++)
                  Transform.translate(
                    offset: Offset(i == 0 ? -10 : 12, i == 0 ? 2 : -2),
                    child: Transform.rotate(
                      angle: i == 0 ? -.15 : .12,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: Image.asset(
                          CardDesign.values[i].asset,
                          width: 82,
                          height: 123,
                          fit: BoxFit.cover,
                          cacheWidth: 220,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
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
  );
}
