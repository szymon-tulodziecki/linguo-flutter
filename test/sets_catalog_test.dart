import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:linguo/data/captured_word.dart';
import 'package:linguo/screens/sets_screen.dart';
import 'package:linguo/widgets/catalog_search.dart';
import 'package:linguo/widgets/sets/collection_tile.dart';
import 'package:linguo/widgets/sets/set_word_row.dart';

void main() {
  testWidgets(
    'translation is edited beside the word and saved on Done or leaving',
    (tester) async {
      final saved = <String>[];
      final word = CapturedWord(
        word: 'read',
        translation: 'czytać',
        sentence: '',
        addedAt: DateTime(2026),
        due: DateTime(2026),
      );
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SetWordRow(
              word: word,
              onSave: (value) async {
                saved.add(value);
              },
              onDuplicate: () {},
              onRemove: () async {},
            ),
          ),
        ),
      );
      final field = find.byType(TextField);
      expect(
        tester.getRect(find.text('read')).right,
        lessThan(tester.getRect(field).left),
      );
      await tester.enterText(field, 'odczytać');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pump();
      expect(saved, ['odczytać']);
      await tester.enterText(field, 'przeczytać');
      await tester.pumpWidget(const SizedBox());
      expect(saved, ['odczytać', 'przeczytać']);
    },
  );
  testWidgets('a swipe removes only the chosen row', (tester) async {
    final words = ['read', 'write'];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, refresh) => Column(
              children: [
                for (final name in words)
                  SetWordRow(
                    key: ValueKey(name),
                    word: CapturedWord(
                      word: name,
                      translation: 'translation',
                      sentence: '',
                      addedAt: DateTime(2026),
                      due: DateTime(2026),
                    ),
                    onSave: (_) async {},
                    onDuplicate: () {},
                    onRemove: () async {
                      refresh(() => words.remove(name));
                    },
                  ),
              ],
            ),
          ),
        ),
      ),
    );
    final rows = find.byType(SetWordRow);
    expect(
      tester.getRect(rows.first).bottom,
      lessThanOrEqualTo(tester.getRect(rows.last).top),
    );
    expect(
      find.descendant(of: rows, matching: find.byTooltip('Duplicate word')),
      findsNWidgets(2),
    );
    await tester.dragFrom(
      tester.getCenter(find.text('write')),
      const Offset(-650, 0),
    );
    await tester.pumpAndSettle();
    expect(words, ['read']);
  });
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
              onOpenLibrary: () {},
              loadBooks: () async => [],
              loadWords: () async => words,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final header = tester.getRect(find.byType(CatalogSearch));
      final book = tester.getRect(find.byType(CollectionTile));
      final sort = tester.getRect(find.byTooltip('Sort, words and trash'));
      expect(header.contains(sort.center), isTrue);
      expect(book.top - header.bottom, greaterThanOrEqualTo(12));
      final row = find.text('The Forerunner').last;
      expect(find.text('Set 2'), findsOneWidget);
      await tester.tap(row);
      await tester.pumpAndSettle();
      expect(find.text('Set 2'), findsNothing);
      await tester.tap(row);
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
      final settings = find.byTooltip('Set options');
      final title = tester.getRect(
        find.descendant(of: find.byType(AppBar), matching: find.text('Set 2')),
      );
      expect(tester.getRect(settings).left, greaterThan(title.right));
      expect(
        find.descendant(
          of: settings,
          matching: find.byIcon(Icons.settings_outlined),
        ),
        findsOneWidget,
      );
      await tester.tap(settings);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Merge sets'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(CheckboxListTile, 'Set 1'));
      await tester.pumpAndSettle();
      expect(find.text('21 unique words'), findsOneWidget);
    },
  );
}
