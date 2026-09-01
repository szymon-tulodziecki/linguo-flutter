import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:linguo/app/app_shell.dart';
import 'package:linguo/data/captured_word.dart';
import 'package:linguo/data/library_book.dart';
import 'package:linguo/screens/login_screen.dart';
import 'package:linguo/screens/review_session_screen.dart';
import 'package:linguo/theme/app_theme.dart';

Future<List<LibraryBook>> emptyShelf() async => [];

Future<List<CapturedWord>> noWords() async => [];

CapturedWord word(String text) => CapturedWord(
  word: text,
  sentence: 'He fished alone in a $text in the Gulf Stream.',
  translation: 'łódka',
  addedAt: DateTime.now(),
  due: DateTime.now(),
);

Widget app(Widget home) => MaterialApp(theme: buildAppTheme(), home: home);

Widget shell({int tab = 0, Future<List<CapturedWord>> Function()? words}) => app(
  AppShell(
    initialIndex: tab,
    loadBooks: emptyShelf,
    loadWords: words ?? noWords,
  ),
);

void main() {
  testWidgets('login leads to the dashboard, not back to itself', (
    tester,
  ) async {
    await tester.pumpWidget(app(const LoginScreen()));

    expect(find.text('Zaloguj się'), findsOneWidget);

    await tester.ensureVisible(find.text('Zaloguj się'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Zaloguj się'));
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump();

    expect(find.text('Pulpit'), findsWidgets);
    expect(find.text('Zaloguj się'), findsNothing);
  });

  testWidgets('bottom navigation reaches every section', (tester) async {
    await tester.pumpWidget(shell());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Czytaj').last);
    await tester.pumpAndSettle();
    expect(find.text('Moje książki'), findsOneWidget);

    await tester.tap(find.text('Fiszki').last);
    await tester.pumpAndSettle();
    expect(find.text('Zacznij sesję'), findsOneWidget);

    await tester.tap(find.text('Słownik').last);
    await tester.pumpAndSettle();
    expect(find.text('Szukaj słowa'), findsOneWidget);
  });

  testWidgets('an empty shelf asks for a book instead of showing nothing', (
    tester,
  ) async {
    await tester.pumpWidget(shell(tab: 1));
    await tester.pumpAndSettle();

    expect(find.text('Dodaj EPUB'), findsWidgets);
  });

  testWidgets('an empty dictionary says how words get there', (tester) async {
    await tester.pumpWidget(shell(tab: 3));
    await tester.pumpAndSettle();

    expect(find.text('Słownik jest pusty'), findsOneWidget);
  });

  testWidgets('review session reveals the translation before grading', (
    tester,
  ) async {
    await tester.pumpWidget(
      app(ReviewSessionScreen(loadDue: () async => [word('skiff')])),
    );
    await tester.pumpAndSettle();

    expect(find.text('Wiem'), findsNothing);

    await tester.tap(find.text('Pokaż tłumaczenie'));
    await tester.pumpAndSettle();

    expect(find.text('Wiem'), findsOneWidget);
    expect(find.text('Nie wiem'), findsOneWidget);
  });

  testWidgets('a session with nothing due does not crash', (tester) async {
    await tester.pumpWidget(app(ReviewSessionScreen(loadDue: noWords)));
    await tester.pumpAndSettle();

    expect(find.text('Nic na dziś'), findsOneWidget);
  });
}
