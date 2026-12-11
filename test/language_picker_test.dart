import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:linguo/data/captured_word.dart';
import 'package:linguo/services/study_account.dart';
import 'package:linguo/theme/app_theme.dart';
import 'package:linguo/widgets/language_picker.dart';
import 'package:linguo/widgets/sets/set_language_dialog.dart';
import 'package:linguo/app/study_scope.dart';
import 'package:linguo/services/study.dart';

Widget opener(Future<void> Function(BuildContext) open, double scale) =>
    StudyScope(
      study: study,
      child: MaterialApp(
        theme: buildAppTheme(),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(scale)),
          child: child!,
        ),
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => open(context),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );

void onyx(WidgetTester tester) {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(572, 772);
  addTearDown(tester.view.reset);
}

late Study study;

void main() {
  setUp(() => study = Study(StudyAccount.inMemory()));
  for (final scale in [0.85, 1.0, 1.3]) {
    testWidgets('a book asks only for its reading language at $scale', (
      tester,
    ) async {
      onyx(tester);
      await tester.pumpWidget(
        opener(
          (context) =>
              showLanguagePicker(context, bookId: 'book', bookLanguage: 'en'),
          scale,
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();

      expect(find.text('Book language'), findsOneWidget);
      expect(find.text('Translate new words into'), findsNothing);
      final hint = tester.getRect(find.textContaining('From this EPUB'));
      final save = tester.getRect(find.text('Save'));
      expect(hint.bottom, lessThanOrEqualTo(save.top));
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('settings ask only for the native language', (tester) async {
    onyx(tester);
    await tester.pumpWidget(
      opener((context) => showLanguagePicker(context), 1.3),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    expect(find.text('Native language'), findsOneWidget);
    expect(find.text('Reading in'), findsNothing);
    expect(find.text(nativeLanguageHelp), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  for (final (button, newSet) in [
    ('Create a new set in Español', true),
    ('Convert this set to Español', false),
  ]) {
    testWidgets('changing a set language asks first: $button', (tester) async {
      onyx(tester);
      LanguageChange? change;
      final word = CapturedWord(
        word: 'apple',
        translation: 'jabłko',
        sentence: '',
        addedAt: DateTime(2026),
        due: DateTime(2026),
        sourceLanguage: 'en',
        targetLanguage: 'pl',
      );
      await tester.pumpWidget(
        opener((context) async {
          change = await chooseSetLanguage(context, word);
        }, 1.0),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      expect(find.text('English → Polski'), findsOneWidget);
      expect(find.textContaining('Convert this set'), findsNothing);

      await tester.tap(find.byType(DropdownButtonFormField<String>));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Español').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text(button));
      await tester.pumpAndSettle();

      expect(change, (target: 'es', newSet: newSet));
    });
  }

  testWidgets(
    'the native language saves alone, even matching the reading default',
    (tester) async {
      onyx(tester);
      study = Study(StudyAccount.inMemory());
      await study.preferences.setLanguages(from: 'en', to: 'pl');
      await tester.pumpWidget(
        opener((context) => showLanguagePicker(context), 1.0),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(DropdownButtonFormField<String>));
      await tester.pumpAndSettle();
      await tester.tap(find.text('English').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(study.preferences.targetLanguage, 'en');
      expect(find.text('Native language'), findsNothing);
    },
  );

  testWidgets('a book in the native language explains what to change', (
    tester,
  ) async {
    onyx(tester);
    study = Study(StudyAccount.inMemory());
    await study.preferences.setLanguages(from: 'auto', to: 'en');
    await tester.pumpWidget(
      opener(
        (context) =>
            showLanguagePicker(context, bookId: 'book', bookLanguage: 'en'),
        1.0,
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.text(sameAsNative), findsOneWidget);
  });
}
