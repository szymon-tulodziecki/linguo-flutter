import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:linguo/data/captured_word.dart';
import 'package:linguo/screens/typing_review_screen.dart';
import 'package:linguo/theme/app_theme.dart';

CapturedWord skiff() => CapturedWord(
  word: 'skiff',
  translation: 'łódka',
  sentence: 'He fished alone in a skiff today.',
  addedAt: DateTime.now(),
  due: DateTime.now(),
);

Widget screen(List<CapturedWord> queue) => MaterialApp(
  theme: buildAppTheme(),
  home: TypingReviewScreen(
    loadDue: () async => queue,
    saveReview: (_) async {},
    requireCorrection: false,
  ),
);

void main() {
  testWidgets(
    'unknown requires a visible correction, and retyping it ends the word',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(360, 740);
      tester.view.viewInsets = const FakeViewPadding(bottom: 280);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetViewInsets);
      final saved = <CapturedWord>[];
      await tester.pumpWidget(
        MaterialApp(
          theme: buildAppTheme(),
          home: TypingReviewScreen(
            loadDue: () async => [skiff()],
            requireCorrection: true,
            saveReview: (w) async => saved.add(w),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(FilledButton), findsOneWidget);
      expect(find.text('Check'), findsNothing);
      await tester.enterText(find.byType(TextField), 'abc');
      await tester.pump();
      expect(find.text("I don't know"), findsNothing);
      expect(find.text('Check'), findsOneWidget);
      await tester.enterText(find.byType(TextField), '   ');
      await tester.pump();
      await tester.tap(find.text("I don't know"));
      await tester.pumpAndSettle();
      expect(find.text('Word to remember'), findsOneWidget);
      expect(find.text('Confirm correction').hitTestable(), findsOneWidget);
      expect(find.byType(TextField).hitTestable(), findsOneWidget);
      expect(find.text('skiff'), findsOneWidget);
      await tester.tap(find.text('Confirm correction'));
      await tester.pumpAndSettle();
      expect(find.text('Copy the spelling shown below.'), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'skiff');
      await tester.pump();
      expect(find.text('Copy the spelling shown below.'), findsNothing);
      await tester.tap(find.text('Confirm correction'));
      await tester.pumpAndSettle();
      expect(find.text('Set complete'), findsOneWidget);
      expect(find.byType(LinearProgressIndicator), findsNothing);
      expect(saved, hasLength(1));
      expect(saved.single.lapses, 1);
    },
  );
  for (final size in [const Size(840, 632), const Size(360, 640)]) {
    testWidgets('the correction stays in view while retyping at $size', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = size;
      tester.view.viewInsets = const FakeViewPadding(bottom: 300);
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          theme: buildAppTheme(),
          home: TypingReviewScreen(
            loadDue: () async => [skiff()],
            saveReview: (_) async {},
            requireCorrection: true,
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'boat');
      await tester.pump();
      await tester.tap(find.text('Check'));
      await tester.pumpAndSettle();
      expect(find.text('skiff').hitTestable(), findsOneWidget);
      expect(find.byType(TextField).hitTestable(), findsOneWidget);
      await tester.tap(find.text('Confirm correction'));
      await tester.pumpAndSettle();
      expect(find.text('skiff').hitTestable(), findsOneWidget);
    });
  }

  testWidgets('the prompt is only the translation and the answer field', (
    tester,
  ) async {
    await tester.pumpWidget(screen([skiff()]));
    await tester.pumpAndSettle();

    expect(find.text('łódka'), findsOneWidget);
    expect(find.textContaining('He fished'), findsNothing);
    expect(find.text('Write in English'), findsOneWidget);
    expect(
      tester.getSemantics(find.byType(EditableText)).label,
      contains('Write in English'),
    );
    expect(find.text('skiff'), findsNothing);
  });

  testWidgets('a wrong answer shows the word it was looking for', (
    tester,
  ) async {
    await tester.pumpWidget(screen([skiff()]));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'boat');
    await tester.pump();
    await tester.tap(find.text('Check'));
    await tester.pumpAndSettle();

    expect(find.text('skiff'), findsOneWidget);
    expect(find.text('Continue'), findsOneWidget);
  });

  testWidgets('a correct answer does not reveal a correction', (tester) async {
    await tester.pumpWidget(screen([skiff()]));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), '  SKIFF ');
    await tester.pump();
    await tester.tap(find.text('Check'));
    await tester.pumpAndSettle();

    expect(find.text('Correct'), findsOneWidget);
    expect(find.text('Incorrect answer'), findsNothing);
    expect(find.text('Next'), findsOneWidget);
  });

  testWidgets('an empty queue does not crash', (tester) async {
    await tester.pumpWidget(screen([]));
    await tester.pumpAndSettle();

    expect(find.text('Nothing due'), findsOneWidget);
  });

  testWidgets(
    'a missed word returns and completion requires typing it correctly',
    (tester) async {
      final other = CapturedWord(
        word: 'sail',
        translation: 'żagiel',
        sentence: 'A sentence never displayed.',
        addedAt: DateTime.now(),
        due: DateTime.now(),
      );
      await tester.pumpWidget(screen([skiff(), other]));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'boat');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      expect(find.text('skiff'), findsOneWidget);
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      expect(find.text('żagiel'), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'sail');
      await tester.pump();
      await tester.tap(find.text('Check'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Next'));
      await tester.pumpAndSettle();
      expect(find.text('łódka'), findsOneWidget);
      expect(find.text('Set complete'), findsNothing);
      await tester.enterText(find.byType(TextField), 'skiff');
      await tester.pump();
      await tester.tap(find.text('Check'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Next'));
      await tester.pumpAndSettle();
      expect(find.text('Set complete'), findsOneWidget);
      expect(find.byType(TextField), findsNothing);
    },
  );

  testWidgets(
    'a wrong answer focuses the retype field and keeps it above the keyboard',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(572, 772);
      tester.view.viewInsets = const FakeViewPadding(bottom: 320);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetViewInsets);
      await tester.pumpWidget(
        MaterialApp(
          theme: buildAppTheme(),
          home: TypingReviewScreen(
            loadDue: () async => [skiff()],
            requireCorrection: true,
            saveReview: (_) async {},
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'abc');
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pump();
      await tester.tap(find.text('Check'));
      await tester.pumpAndSettle();

      final field = find.byType(TextField);
      expect(tester.widget<TextField>(field).focusNode!.hasFocus, isTrue);
      expect(tester.getRect(field).bottom, lessThanOrEqualTo(772 - 320));
      expect(field.hitTestable(), findsOneWidget);
    },
  );

  testWidgets(
    'I don\'t know from the keyboard scrolls the retype field into view',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(572, 772);
      tester.view.viewInsets = const FakeViewPadding(bottom: 320);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetViewInsets);
      await tester.pumpWidget(
        MaterialApp(
          theme: buildAppTheme(),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: const TextScaler.linear(1.3)),
            child: child!,
          ),
          home: TypingReviewScreen(
            loadDue: () async => [skiff()],
            requireCorrection: true,
            saveReview: (_) async {},
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.showKeyboard(find.byType(TextField));
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();

      final field = find.byType(TextField);
      expect(tester.widget<TextField>(field).focusNode!.hasFocus, isTrue);
      expect(tester.getRect(field).bottom, lessThanOrEqualTo(772 - 320));
      expect(field.hitTestable(), findsOneWidget);

      await tester.enterText(field, 'skif');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      expect(tester.getRect(field).bottom, lessThanOrEqualTo(772 - 320));
      expect(field.hitTestable(), findsOneWidget);
    },
  );
}
