import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:linguo/app/study_scope.dart';
import 'package:linguo/data/captured_word.dart';
import 'package:linguo/services/study.dart';
import 'package:linguo/services/study_account.dart';
import 'package:linguo/services/translation_queue.dart';
import 'package:linguo/theme/app_theme.dart';
import 'package:linguo/widgets/word_editor.dart';

final word = CapturedWord(
  word: 'apple',
  sentence: 'An apple a day.',
  bookId: 'book',
  bookTitle: 'A book',
  sourceLanguage: 'en',
  targetLanguage: 'pl',
  addedAt: DateTime(2026),
  due: DateTime(2026),
);

Study studyTranslating(
  Future<String> Function(String word, String from, String to) translate,
) => Study(
  StudyAccount.inMemory(),
  translations: (words) => TranslationQueue(
    words,
    inContext: (batch) async => {},
    translateWord: translate,
  ),
);

Future<void> openEditor(WidgetTester tester, Study study) async {
  await tester.pumpWidget(
    StudyScope(
      study: study,
      child: MaterialApp(
        theme: buildAppTheme(),
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => editWord(context, word),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('open'));
  await tester.pumpAndSettle();
}

Future<void> save(WidgetTester tester) async {
  await tester.tap(find.text('Save translation'));
  await tester.runAsync(() => Future<void>.delayed(Duration.zero));
  await tester.pumpAndSettle();
}

Future<CapturedWord> saved(WidgetTester tester, Study study) async =>
    (await tester.runAsync(study.words.load))!.single;

void main() {
  testWidgets('shows the word and its sentence', (tester) async {
    final study = studyTranslating((_, _, _) async => 'jabłko');
    await tester.runAsync(() => study.words.add(word));
    await openEditor(tester, study);
    expect(find.text('apple'), findsOneWidget);
    expect(find.text('An apple a day.'), findsOneWidget);
    expect(find.text('Translate automatically'), findsOneWidget);
  });

  testWidgets('an empty translation is not saved', (tester) async {
    final study = studyTranslating((_, _, _) async => 'jabłko');
    await tester.runAsync(() => study.words.add(word));
    await openEditor(tester, study);
    await tester.tap(find.text('Save translation'));
    await tester.pump();
    expect(find.text('Enter a translation.'), findsOneWidget);
    expect(find.text('Save translation'), findsOneWidget);
  });

  testWidgets('a typed translation is saved and the sheet closes', (
    tester,
  ) async {
    final study = studyTranslating((_, _, _) async => 'jabłko');
    await tester.runAsync(() => study.words.add(word));
    await openEditor(tester, study);
    await tester.enterText(find.byType(TextField), 'jabłuszko');
    await save(tester);
    expect(find.text('Save translation'), findsNothing);
    expect((await saved(tester, study)).translation, 'jabłuszko');
  });

  testWidgets('a suggested translation fills the field and is saved', (
    tester,
  ) async {
    final study = studyTranslating((_, _, _) async => 'jabłko');
    await tester.runAsync(() => study.words.add(word));
    await openEditor(tester, study);
    await tester.tap(find.text('Translate automatically'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(TextField, 'jabłko'), findsOneWidget);
    await save(tester);
    expect(find.text('Save translation'), findsNothing);
    expect((await saved(tester, study)).translation, 'jabłko');
  });

  testWidgets('a refused suggestion shows its reason', (tester) async {
    final study = studyTranslating(
      (_, _, _) async => throw const FormatException('No translation found.'),
    );
    await tester.runAsync(() => study.words.add(word));
    await openEditor(tester, study);
    await tester.tap(find.text('Translate automatically'));
    await tester.pumpAndSettle();
    expect(find.text('No translation found.'), findsOneWidget);
    expect(find.text('Translate automatically'), findsOneWidget);
  });

  testWidgets('an unavailable service asks for a manual translation', (
    tester,
  ) async {
    final study = studyTranslating((_, _, _) async => throw Exception('down'));
    await tester.runAsync(() => study.words.add(word));
    await openEditor(tester, study);
    await tester.tap(find.text('Translate automatically'));
    await tester.pumpAndSettle();
    expect(
      find.text('Translation unavailable. Try later or enter it yourself.'),
      findsOneWidget,
    );
  });
}
