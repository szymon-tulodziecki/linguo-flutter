import 'package:flutter_test/flutter_test.dart';
import 'package:linguo/app/app_shell.dart';
import 'package:linguo/data/captured_word.dart';
import 'package:linguo/theme/app_theme.dart';
import 'package:linguo/widgets/sets/collection_tile.dart';
import 'package:linguo/widgets/sets/set_catalog_rows.dart';
import 'package:material_ui/material_ui.dart';

final List<CapturedWord> _words = List.generate(
  45,
  (i) => CapturedWord(
    word: 'word$i',
    translation: 'słowo$i',
    sentence: '',
    bookId: 'book',
    bookTitle: 'The Old Man and the Sea',
    addedAt: DateTime(2026, 1, 1).add(Duration(seconds: i)),
    due: DateTime(2099),
  ),
);

ShapeBorder? _tileShape(WidgetTester tester) => tester
    .widget<Material>(
      find
          .descendant(
            of: find.byType(CollectionTile),
            matching: find.byType(Material),
          )
          .first,
    )
    .shape;

void main() {
  for (final eink in [false, true]) {
    testWidgets('an expanded collection stands out and nests its sets '
        '(e-ink: $eink)', (tester) async {
      tester.view.physicalSize = const Size(412, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          theme: buildAppTheme(eink: eink),
          home: AppShell(
            initialIndex: 3,
            loadBooks: () async => const [],
            loadWords: () async => _words,
          ),
        ),
      );
      await tester.pumpAndSettle();
      final row = find.descendant(
        of: find.byType(CollectionTile),
        matching: find.text('The Old Man and the Sea'),
      );
      expect(find.byType(SetTile), findsWidgets);
      await tester.tap(row);
      await tester.pumpAndSettle();
      final closed = _tileShape(tester)! as RoundedRectangleBorder;
      expect(closed.side.width, 1);
      expect(find.byType(SetTile), findsNothing);

      await tester.tap(row);
      await tester.pumpAndSettle();
      final open = _tileShape(tester)! as RoundedRectangleBorder;
      expect(open.side.width, 2);
      final tile = tester.getRect(find.byType(CollectionTile));
      final sets = find.byType(SetTile);
      expect(sets, findsWidgets);
      final nested = find
          .descendant(of: sets.first, matching: find.byType(DecoratedBox))
          .first;
      expect(tester.getRect(nested).left, greaterThan(tile.left));
    });
  }
}
