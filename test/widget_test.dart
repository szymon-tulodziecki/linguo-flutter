import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:linguo/screens/home_screen.dart';
import 'package:linguo/screens/reader_screen.dart';
import 'package:linguo/theme/linguo_theme.dart';
import 'package:linguo/utils/plural.dart';

Widget _app(Widget home) => MaterialApp(theme: buildLinguoTheme(), home: home);

void main() {
  testWidgets('home leads with the book and the word caught in it', (
    tester,
  ) async {
    await tester.pumpWidget(_app(const HomeScreen()));

    expect(find.text('Linguo'), findsOneWidget);
    expect(find.text('The Old Man and the Sea'), findsOneWidget);
    expect(find.text('skiff'), findsNWidgets(2));
    expect(find.text('Czytaj dalej'), findsOneWidget);
  });

  testWidgets('home reaches the shelf', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: buildLinguoTheme(),
        routes: {
          '/': (_) => const HomeScreen(),
          '/reader': (_) => const ReaderScreen(),
        },
      ),
    );

    await tester.scrollUntilVisible(find.text('Moje książki'), 200);
    await tester.tap(find.text('Moje książki'));
    await tester.pumpAndSettle();

    expect(find.text('Półka jest pusta'), findsOneWidget);
    expect(find.text('Wybierz plik EPUB'), findsOneWidget);
  });

  testWidgets(
    'the shelf says what it cannot do yet, rather than doing nothing',
    (tester) async {
      await tester.pumpWidget(_app(const ReaderScreen()));

      await tester.tap(find.text('Wybierz plik EPUB'));
      await tester.pump();

      expect(find.text('Wgrywanie plików jeszcze nie działa.'), findsOneWidget);
    },
  );

  group('Polish plural agreement', () {
    test('picks the right ending for the counts the ledger produces', () {
      expect(plural(1, 'słowo', 'słowa', 'słów'), 'słowo');
      expect(plural(3, 'słowo', 'słowa', 'słów'), 'słowa');
      expect(plural(5, 'słowo', 'słowa', 'słów'), 'słów');
      expect(plural(12, 'słowo', 'słowa', 'słów'), 'słów');
      expect(plural(22, 'słowo', 'słowa', 'słów'), 'słowa');
      expect(plural(67, 'słowo', 'słowa', 'słów'), 'słów');
      expect(plural(0, 'słowo', 'słowa', 'słów'), 'słów');
    });
  });
}
