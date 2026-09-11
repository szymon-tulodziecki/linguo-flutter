import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:linguo/data/captured_word.dart';
import 'package:linguo/screens/flashcards_tab.dart';
import 'package:linguo/screens/review_session_screen.dart';
import 'package:linguo/screens/typing_review_screen.dart';
import 'package:linguo/theme/app_theme.dart';

final words = List.generate(
  21,
  (i) => CapturedWord(
    word: 'word$i',
    translation: 'słowo$i',
    sentence: 'Context should not appear in practice.',
    bookId: 'book',
    bookTitle: 'The Old Man and the Sea',
    addedAt: DateTime(2026, 1, 1).add(Duration(seconds: i)),
    due: DateTime(2099),
  ),
);

void main() {
  for (final size in [const Size(320, 740), const Size(1000, 800)]) {
    testWidgets('learning and cards fit at ${size.width} with large text', (
      tester,
    ) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      Widget app(Widget child) => MaterialApp(
        key: UniqueKey(),
        theme: buildAppTheme(),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: const TextScaler.linear(1.3)),
          child: child!,
        ),
        home: child,
      );
      await tester.pumpWidget(app(FlashcardsTab(loadWords: () async => words)));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('Set 2'),
        250,
        scrollable: find.byType(Scrollable).last,
      );
      expect(find.text('Set 2'), findsOneWidget);
      await tester.tap(find.text('Flashcards'));
      await tester.pumpAndSettle();
      expect(find.text('Only words due'), findsNothing);
      await tester.scrollUntilVisible(
        find.text('Explore cards').last,
        150,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.tap(find.text('Explore cards').last);
      await tester.pumpAndSettle();
      expect(find.text('1 of 1'), findsOneWidget);
      await tester.tap(find.text('Flip card'));
      await tester.pumpAndSettle();
      expect(find.text('słowo20'), findsOneWidget);
      await tester.pumpWidget(
        app(
          TypingReviewScreen(
            loadDue: () async => [words.first],
            saveReview: (_) async {},
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'word0');
      await tester.tap(find.text('Check'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Next'));
      await tester.pumpAndSettle();
      expect(find.text('Set complete'), findsOneWidget);
    });
  }

  testWidgets('due filter never removes cards from flashcard browsing', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(),
        home: FlashcardsTab(loadWords: () async => [words.first]),
      ),
    );
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Only words due'),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.tap(find.text('Only words due'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Start session'),
      150,
      scrollable: find.byType(Scrollable).last,
    );
    expect(find.text('0 to practise · 0 due now'), findsOneWidget);
    await tester.tap(find.text('Flashcards'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Explore cards'),
      150,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.tap(find.text('Explore cards'));
    await tester.pumpAndSettle();
    expect(find.byType(ReviewSessionScreen), findsOneWidget);
    expect(find.text('1 of 1'), findsOneWidget);
  });
}
