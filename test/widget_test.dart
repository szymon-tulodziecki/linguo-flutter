import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:linguo/app/app_shell.dart';
import 'package:linguo/data/library_book.dart';
import 'package:linguo/screens/login_screen.dart';
import 'package:linguo/theme/app_theme.dart';

Future<List<LibraryBook>> emptyShelf() async => [];

Widget app(Widget home) => MaterialApp(theme: buildAppTheme(), home: home);

void main() {
  testWidgets('login leads to the dashboard, not back to itself', (
    tester,
  ) async {
    await tester.pumpWidget(app(const LoginScreen()));

    expect(find.text('Zaloguj się'), findsOneWidget);

    await tester.tap(find.text('Zaloguj się'));
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump();

    expect(find.text('Pulpit'), findsWidgets);
    expect(find.text('Zaloguj się'), findsNothing);
  });

  testWidgets('bottom navigation reaches every section', (tester) async {
    await tester.pumpWidget(app(AppShell(loadBooks: emptyShelf)));
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.menu_book_outlined));
    await tester.pumpAndSettle();
    expect(find.text('Moje książki'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.style_outlined).last);
    await tester.pumpAndSettle();
    expect(find.text('Zacznij sesję'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.translate_outlined).last);
    await tester.pumpAndSettle();
    expect(find.text('Szukaj słowa'), findsOneWidget);
  });

  testWidgets('an empty shelf asks for a book instead of showing nothing', (
    tester,
  ) async {
    await tester.pumpWidget(app(AppShell(initialIndex: 1, loadBooks: emptyShelf)));
    await tester.pumpAndSettle();

    expect(find.text('Dodaj EPUB'), findsWidgets);
  });

  testWidgets('review session reveals the translation before grading', (
    tester,
  ) async {
    await tester.pumpWidget(app(AppShell(initialIndex: 2, loadBooks: emptyShelf)));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Zacznij sesję'));
    await tester.pumpAndSettle();

    expect(find.text('Wiem'), findsNothing);

    await tester.tap(find.text('Pokaż tłumaczenie'));
    await tester.pumpAndSettle();

    expect(find.text('Wiem'), findsOneWidget);
    expect(find.text('Nie wiem'), findsOneWidget);
  });
}
