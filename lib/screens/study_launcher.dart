import 'package:flutter/material.dart';

import '../data/captured_word.dart';
import '../services/translation_queue.dart';
import 'quiz_screen.dart';
import 'review_session_screen.dart';
import 'typing_review_screen.dart';

enum StudyMode {
  typing('Typing'),
  flashcards('Flashcards'),
  quiz('Quiz');

  const StudyMode(this.label);
  final String label;
}

Future<void> launchStudy(
  BuildContext context,
  List<CapturedWord> words,
  StudyMode mode, {
  String? title,
  bool fromSets = false,
}) async {
  translateWaitingWords();
  final ready = words.where((w) => w.hasTranslation).toList();
  if (ready.isEmpty) return;
  await Navigator.push(
    context,
    MaterialPageRoute(
      builder: (_) => switch (mode) {
        StudyMode.typing => TypingReviewScreen(
          title: title,
          loadDue: () async => ready,
          fromSets: fromSets,
        ),
        StudyMode.flashcards => ReviewSessionScreen(
          loadWords: () async => ready,
          title: title,
          fromSets: fromSets,
        ),
        StudyMode.quiz => QuizScreen(
          words: ready,
          title: title,
          fromSets: fromSets,
        ),
      },
    ),
  );
}
