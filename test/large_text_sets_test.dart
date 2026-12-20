import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:linguo/data/captured_word.dart';
import 'package:linguo/screens/sets_screen.dart';
import 'package:linguo/theme/app_theme.dart';
import 'package:linguo/widgets/sets/current_set_card.dart';
import 'package:linguo/widgets/sets/set_catalog_rows.dart';
import 'package:linguo/widgets/sets/set_word_row.dart';

List<CapturedWord> words() => List.generate(
  21,
  (i) => CapturedWord(
    word: 'unbelievably$i',
    sentence: '',
    translation: 'niewiarygodnie$i',
    bookTitle: 'The Forerunner of Long Titles',
    addedAt: DateTime(2026, 1, i + 1),
    due: DateTime(2026),
  ),
);

Widget app(bool eink, Widget home) => MaterialApp(
  theme: buildAppTheme(eink: eink),
  builder: (context, child) => MediaQuery(
    data: MediaQuery.of(context)
        .copyWith(textScaler: const TextScaler.linear(2)),
    child: child!,
  ),
  home: Scaffold(body: home),
);

void main() {
  for (final eink in [false, true]) {
    final mode = eink ? 'e-ink' : 'colour';

    testWidgets('sets catalogue fits a narrow phone at 200% text in $mode', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final list = words();
      await tester.pumpWidget(
        app(
          eink,
          SetsScreen(
            onOpenLibrary: () {},
            loadBooks: () async => [],
            loadWords: () async => list,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.byType(CurrentSetCard), findsOneWidget);
      final set = find.descendant(
        of: find.byType(SetTile),
        matching: find.text('Set 1'),
      );
      if (eink) {
        await tester.tap(find.byTooltip('Next page'));
        await tester.pumpAndSettle();
      } else {
        await tester.scrollUntilVisible(
          set,
          120,
          scrollable: find.byType(Scrollable).first,
        );
      }
      expect(set, findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('set editor rows fit a narrow phone at 200% text in $mode', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final word = words().first;
      await tester.pumpWidget(
        app(
          eink,
          SetWordRow(
            word: word,
            onSave: (_) async {},
            onRemove: () async {},
            onDuplicate: () {},
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      final copy = tester.getRect(find.byTooltip('Duplicate word'));
      final remove = tester.getRect(find.byTooltip('Remove from set'));
      final field = tester.getRect(find.byType(TextField));
      expect(remove.right, lessThanOrEqualTo(320));
      expect(field.width, greaterThanOrEqualTo(100));
      expect(copy.left, greaterThanOrEqualTo(field.right));
      expect(
        remove.center.dx - copy.center.dx,
        greaterThanOrEqualTo(kMinInteractiveDimension),
      );
    });
  }
}
