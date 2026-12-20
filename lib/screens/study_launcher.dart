import 'package:material_ui/material_ui.dart';

import '../data/answer_alphabet.dart';
import '../data/captured_word.dart';
import '../data/quiz_question.dart';
import 'quiz_screen.dart';
import 'review_session_screen.dart';
import 'typing_review_screen.dart';
import '../app/study_scope.dart';

enum StudyMode {
  typing('Typing'),
  flashcards('Flashcards'),
  quiz('Quiz');

  const StudyMode(this.label);
  final String label;

  String? whyUnavailable(List<CapturedWord> words, List<CapturedWord> all) =>
      switch (this) {
        quiz when !quizFits(words, others: quizOthers(words, all)) =>
          'Needs two different translations',
        typing when words.isNotEmpty && !words.any(canBeTyped) =>
          'Needs another keyboard',
        _ => null,
      };

  static StudyMode forPlan(List<CapturedWord> words, List<CapturedWord> all) {
    final ready = words.where((word) => word.hasTranslation).toList();
    return [
      quiz,
      typing,
      flashcards,
    ].firstWhere((mode) => mode.whyUnavailable(ready, all) == null);
  }
}

Future<void> launchPlan(
  BuildContext context,
  List<CapturedWord> words, {
  String title = 'Today',
}) => launchStudy(
  context,
  words,
  StudyMode.forPlan(words, StudyScope.of(context).account.words),
  title: title,
);

Future<void> launchStudy(
  BuildContext context,
  List<CapturedWord> words,
  StudyMode mode, {
  String? title,
  bool fromSets = false,
}) async {
  final study = StudyScope.of(context)..translateWaiting();
  final ready = words.where((w) => w.hasTranslation).toList();
  if (ready.isEmpty) return;
  await Navigator.push(
    context,
    MaterialPageRoute(
      builder: (_) => switch (mode) {
        StudyMode.typing => TypingReviewScreen(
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
          others: quizOthers(ready, study.account.words),
          title: title,
          fromSets: fromSets,
        ),
      },
    ),
  );
}
