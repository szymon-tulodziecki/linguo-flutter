import 'package:flutter/material.dart';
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
  home: TypingReviewScreen(loadDue: () async => queue),
);

void main() {
  testWidgets('the prompt is the translation, with the word blanked out', (
    tester,
  ) async {
    await tester.pumpWidget(screen([skiff()]));
    await tester.pumpAndSettle();

    expect(find.text('łódka'), findsOneWidget);
    expect(find.text('He fished alone in a _____ today.'), findsOneWidget);
    expect(find.text('skiff'), findsNothing);
  });

  testWidgets('a wrong answer shows the word it was looking for', (
    tester,
  ) async {
    await tester.pumpWidget(screen([skiff()]));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'boat');
    await tester.tap(find.text('Sprawdź'));
    await tester.pumpAndSettle();

    expect(find.text('Poprawnie: skiff'), findsOneWidget);
    expect(find.text('Dalej'), findsOneWidget);
  });

  testWidgets('a correct answer does not reveal a correction', (tester) async {
    await tester.pumpWidget(screen([skiff()]));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), '  SKIFF ');
    await tester.tap(find.text('Sprawdź'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Poprawnie:'), findsNothing);
    expect(find.text('Dalej'), findsOneWidget);
  });

  testWidgets('an empty queue does not crash', (tester) async {
    await tester.pumpWidget(screen([]));
    await tester.pumpAndSettle();

    expect(find.text('Nic na dziś'), findsOneWidget);
  });
}
