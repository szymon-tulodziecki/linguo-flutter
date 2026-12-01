import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:linguo/data/captured_word.dart';
import 'package:linguo/screens/sets_screen.dart';
import 'package:linguo/widgets/catalog_search.dart';
import 'package:linguo/widgets/sets/collection_tile.dart';

void main() {
  testWidgets(
    'a compact book row opens its sets inline and edits the selected batch',
    (tester) async {
      final words = List.generate(
        21,
        (i) => CapturedWord(
          word: 'word$i',
          sentence: '',
          translation: 'translation$i',
          bookTitle: 'The Forerunner',
          addedAt: DateTime(2026, 1, i + 1),
          due: DateTime(2026),
        ),
      );
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SetsScreen(
              loadBooks: () async => [],
              loadWords: () async => words,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final header = tester.getRect(find.byType(CatalogSearch));
      final book = tester.getRect(find.byType(CollectionTile));
      final sort = tester.getRect(find.byTooltip('Sort collections'));
      expect(header.contains(sort.center), isTrue);
      expect(book.top - header.bottom, greaterThanOrEqualTo(12));
      expect(find.text('Set 2'), findsNothing);
      await tester.tap(find.text('The Forerunner'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Set 2'));
      await tester.pumpAndSettle();
      expect(find.text('word20'), findsOneWidget);
      expect(find.text('word0'), findsNothing);
      await tester.tap(find.text('Add word'));
      await tester.pumpAndSettle();
      expect(find.widgetWithText(TextFormField, 'Translation'), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Set settings'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Merge sets'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(CheckboxListTile, 'Set 1'));
      await tester.pumpAndSettle();
      expect(find.text('21 unique words'), findsOneWidget);
    },
  );
}
