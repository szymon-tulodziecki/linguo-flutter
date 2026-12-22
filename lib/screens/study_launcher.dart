import 'package:material_ui/material_ui.dart';

import '../data/captured_word.dart';
import '../data/quiz_question.dart';
import '../data/study_mode.dart';
import 'quiz_screen.dart';
import 'review_session_screen.dart';
import 'typing_review_screen.dart';
import '../app/study_scope.dart';

Future<void> launchPlan(
  BuildContext context,
  List<CapturedWord> words, {
  String title = 'Today',
}) => launchStudy(
  context,
  words,
  StudyMode.forPlan(words, StudyScope.of(context).account.words),
  title: title,
  scheduled: true,
);

Future<void> launchStudy(
  BuildContext context,
  List<CapturedWord> words,
  StudyMode mode, {
  String? title,
  bool fromSets = false,
  bool scheduled = false,
}) async {
  final study = StudyScope.of(context)..translateWaiting();
  final ready = words.where((w) => w.hasTranslation).toList();
  if (ready.isEmpty) return;
  await Navigator.push(
    context,
    MaterialPageRoute<void>(
      builder: (_) => switch (mode) {
        StudyMode.typing => TypingReviewScreen(
          loadDue: () async => ready,
          scheduled: scheduled,
          fromSets: fromSets,
        ),
        StudyMode.flashcards => ReviewSessionScreen(
          loadWords: () async => ready,
          title: title,
          fromSets: fromSets,
        ),
        StudyMode.quiz => QuizScreen(
          words: ready,
          others: extraQuizChoices(ready, study.account.words),
          scheduled: scheduled,
          title: title,
          fromSets: fromSets,
        ),
      },
    ),
  );
}
