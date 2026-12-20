import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:linguo/data/captured_word.dart';
import 'package:linguo/screens/flashcards_tab.dart';
import 'package:linguo/theme/app_theme.dart';
import 'package:material_ui/material_ui.dart';

final List<CapturedWord> _words = List.generate(
  4,
  (i) => CapturedWord(
    word: 'word$i',
    translation: 'słowo$i',
    sentence: '',
    bookId: 'book',
    bookTitle: 'Book',
    addedAt: DateTime(2026, 1, 1).add(Duration(seconds: i)),
    due: DateTime(2099),
  ),
);

void main() {
  for (final eink in [false, true]) {
    testWidgets('recent sets draw Linguo mode icons (e-ink: $eink)', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1000, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          theme: buildAppTheme(eink: eink),
          home: FlashcardsTab(
            loadWords: () async => _words,
            loadBooks: () async => [],
          ),
        ),
      );
      await tester.pumpAndSettle();
      final folder = eink ? 'eink' : 'color';
      final icons = tester
          .widgetList<SvgPicture>(find.byType(SvgPicture))
          .map((icon) => (icon.bytesLoader as SvgAssetLoader).assetName)
          .where((name) => name.contains('/study/'))
          .toList();
      expect(icons, [
        'assets/icons/study/$folder/typing.svg',
        'assets/icons/study/$folder/flashcards.svg',
        'assets/icons/study/$folder/quiz.svg',
      ]);
    });
  }
}
