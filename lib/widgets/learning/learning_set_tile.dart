import 'package:flutter/material.dart';

import '../../data/captured_word.dart';
import '../../screens/study_launcher.dart';
import '../../theme/app_theme.dart';
import '../playful.dart';
import '../language_pair.dart';

class LearningSetTile extends StatelessWidget {
  const LearningSetTile({
    super.key,
    required this.words,
    required this.index,
    required this.bookTitle,
    required this.mode,
    required this.dueOnly,
  });
  final List<CapturedWord> words;
  final int index;
  final String bookTitle;
  final StudyMode mode;
  final bool dueOnly;

  @override
  Widget build(BuildContext context) {
    final ready = words
        .where(
          (w) =>
              w.hasTranslation &&
              (mode == StudyMode.flashcards || !dueOnly || w.isDue),
        )
        .toList();
    final quizReady =
        ready.map((w) => w.translation!.trim()).toSet().length >= 2;
    final missing = words.where((w) => !w.hasTranslation).length;
    final canStart = ready.isNotEmpty && (mode != StudyMode.quiz || quizReady);
    return Glass(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: coral.withValues(alpha: .08),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(switch (mode) {
                  StudyMode.typing => Icons.keyboard_alt_outlined,
                  StudyMode.flashcards => Icons.style_outlined,
                  StudyMode.quiz => Icons.fact_check_outlined,
                }, color: coral),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Set ${index + 1}',
                      style: const TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Wrap(
                      spacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          '${words.length} words ·',
                          style: const TextStyle(color: slate),
                        ),
                        LanguagePair(
                          source: words.first.sourceLanguage,
                          target: words.first.targetLanguage,
                          compact: true,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            words.take(4).map((w) => w.word).join('  ·  '),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontFamily: bookFont, fontSize: 17),
          ),
          const SizedBox(height: 14),
          Text(
            mode == StudyMode.flashcards
                ? '${ready.length} cards to explore'
                : '${ready.length} to practise · ${words.where((w) => w.hasTranslation && w.isDue).length} due now',
            style: const TextStyle(color: slate, fontSize: 13),
          ),
          if (missing > 0)
            Text(
              '$missing missing translations — edit in Your vocabulary.',
              style: const TextStyle(color: slate, fontSize: 13),
            ),
          if (mode == StudyMode.quiz && !quizReady)
            const Text(
              'Quiz needs two different translations.',
              style: TextStyle(color: slate, fontSize: 13),
            ),
          const SizedBox(height: 14),
          ChunkyButton(
            label: mode == StudyMode.flashcards
                ? 'Explore cards'
                : 'Start session',
            icon: Icons.arrow_forward,
            onPressed: !canStart
                ? null
                : () => launchStudy(
                    context,
                    ready,
                    mode,
                    title: '$bookTitle · Set ${index + 1}',
                  ),
          ),
        ],
      ),
    );
  }
}
