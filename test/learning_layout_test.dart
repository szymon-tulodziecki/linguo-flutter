import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:linguo/data/captured_word.dart';
import 'package:linguo/screens/flashcards_tab.dart';
import 'package:linguo/screens/review_session_screen.dart';
import 'package:linguo/screens/typing_review_screen.dart';
import 'package:linguo/widgets/sets/batch_card.dart';
import 'package:linguo/theme/app_theme.dart';

final words = List.generate(
  21,
  (i) => CapturedWord(
    word: 'word$i',
    translation: 'słowo$i',
    sentence: 'Hidden context',
    bookId: 'book',
    bookTitle: 'The Old Man and the Sea',
    addedAt: DateTime(2026, 1, 1).add(Duration(seconds: i)),
    due: DateTime(2099),
  ),
);

void main() {
  for (final size in [const Size(320, 740), const Size(1000, 800)]) {
    testWidgets('collection then sets and cards fit at ${size.width}', (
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
      expect(find.text('Set 1'), findsNothing);
      await tester.tap(find.text('Flashcards'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('The Old Man and the Sea'),
        200,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('The Old Man and the Sea'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('Set 2'),
        200,
        scrollable: find.byType(Scrollable).last,
      );
      expect(find.text('Set 2'), findsOneWidget);
      expect(find.text('Only words due'), findsNothing);
      final learn = find.descendant(
        of: find.byType(BatchCard).last,
        matching: find.text('Learn this set'),
      );
      await tester.ensureVisible(learn);
      await tester.pumpAndSettle();
      await tester.tap(learn);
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
  testWidgets('batch due filter never removes flashcards', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(),
        home: Scaffold(
          body: SingleChildScrollView(
            child: BatchCard(index: 0, words: [words.first]),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Only words due'));
    await tester.pumpAndSettle();
    expect(
      tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
      isNull,
    );
    await tester.tap(find.text('Typing · recommended'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Flashcards').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Learn this set'));
    await tester.pumpAndSettle();
    expect(find.byType(ReviewSessionScreen), findsOneWidget);
    expect(find.text('1 of 1'), findsOneWidget);
  });
}
