import 'package:flutter_test/flutter_test.dart';
import 'package:linguo/app/app_shell.dart';
import 'package:linguo/data/study_reminder.dart';
import 'package:linguo/screens/quiz_screen.dart';
import 'package:linguo/services/study.dart';
import 'package:linguo/services/study_account.dart';
import 'package:linguo/services/study_reminders.dart';

import '../integration_test/support.dart';

void main() {
  for (final coldStart in [false, true]) {
    testWidgets('a reminder opens its set, cold start: $coldStart', (
      tester,
    ) async {
      final study = Study(StudyAccount.inMemory());
      addTearDown(study.close);
      addTearDown(() => StudyReminders.instance.opened.value = null);
      await study.account.edit((store, _) async {
        for (final word in sampleWords) {
          await store.add(word);
        }
        await store.add(sampleWords.first.copyWith(bookId: 'other'));
      });
      final reminder = StudyReminder.at(
        DateTime.now(),
        study.account.words,
        study.preferences.collection,
      )!;
      void tapReminder() => StudyReminders.instance.opened.value =
          StudyReminder.target(reminder.payload);
      if (coldStart) tapReminder();
      await tester.pumpWidget(
        themed(
          AppShell(loadBooks: () async => [], loadWords: study.words.load),
          eink: false,
          study: study,
        ),
      );
      await tester.pumpAndSettle();
      if (!coldStart) {
        tapReminder();
        await tester.pumpAndSettle();
      }
      final quiz = tester.widget<QuizScreen>(find.byType(QuizScreen));
      expect(quiz.title, reminder.setTitle);
      expect(
        quiz.words.map((word) => word.identity),
        unorderedEquals(
          sampleWords.where((w) => w.hasTranslation).map((w) => w.identity),
        ),
      );
      expect(StudyReminders.instance.opened.value, isNull);
      expect(tester.takeException(), isNull);
    });
  }
}
