import 'package:flutter/material.dart';

import '../../screens/study_launcher.dart';
import '../../theme/app_theme.dart';
import '../../theme/compact_theme.dart';
import '../../theme/eink_theme.dart';
import 'learning_mode_art.dart';

class LearningIntro extends StatelessWidget {
  const LearningIntro({super.key, required this.mode, this.onOpenLibrary});
  final StudyMode mode;
  final VoidCallback? onOpenLibrary;

  @override
  Widget build(BuildContext context) {
    final paper = isEink(context);
    final empty = onOpenLibrary != null;
    return Container(
      padding: EdgeInsets.all(roomy(context, 16.0, 24.0)),
      decoration: BoxDecoration(
        color: paper
            ? Colors.white
            : switch (mode) {
                StudyMode.typing => const Color(0xFFF0E8D8),
                StudyMode.flashcards => const Color(0xFFE7EBDD),
                StudyMode.quiz => const Color(0xFFF1E4DD),
              },
        border: Border.all(color: paper ? Colors.black : rule),
        borderRadius: BorderRadius.circular(paper ? 14 : 20),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final copy = Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                empty
                    ? 'Build your first set'
                    : switch (mode) {
                        StudyMode.typing => 'Recall the word',
                        StudyMode.flashcards => 'Review your flashcards',
                        StudyMode.quiz => 'Match the meaning',
                      },
                style: TextStyle(
                  fontFamily: bookFont,
                  fontSize: roomy(context, 23.0, 30.0),
                  height: 1.15,
                  color: paperInk(context, ink),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                empty
                    ? 'Save words while reading to practise them here.'
                    : switch (mode) {
                        StudyMode.typing => 'Choose a collection and type each word from its translation.',
                        StudyMode.flashcards => 'Choose a collection and flip each card to see its translation.',
                        StudyMode.quiz => 'Choose a collection and pick the right translation for each word.',
                      },
                style: TextStyle(color: paperInk(context, slate), height: 1.35),
              ),
              if (empty) ...[
                const SizedBox(height: 12),
                FilledButton.icon(
                  onPressed: onOpenLibrary,
                  icon: const Icon(Icons.auto_stories_outlined),
                  label: const Text('Open library'),
                ),
              ],
            ],
          );
          if (constraints.maxWidth < 300) return copy;
          return Row(
            children: [
              Expanded(child: copy),
              const SizedBox(width: 16),
              SizedBox.square(
                dimension: roomy(context, 66.0, 100.0),
                child: FittedBox(child: LearningModeArt(mode: mode)),
              ),
            ],
          );
        },
      ),
    );
  }
}
