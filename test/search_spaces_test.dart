import 'package:flutter_test/flutter_test.dart';
import 'package:linguo/data/captured_word.dart';
import 'package:linguo/data/library_book.dart';
import 'package:linguo/screens/dictionary_tab.dart';
import 'package:linguo/screens/library_screen.dart';
import 'package:linguo/theme/app_theme.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  for (final eink in [false, true]) {
    Future<void> search(WidgetTester tester, Widget screen) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: buildAppTheme(eink: eink),
          home: screen,
        ),
      );
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'apple ');
      await tester.pumpAndSettle();
    }

    testWidgets('a space after a word still finds it, eink: $eink', (
      tester,
    ) async {
      final word = CapturedWord(
        word: 'apple',
        translation: 'jabłko',
        sentence: '',
        addedAt: DateTime(2026),
        due: DateTime(2026),
      );
      await search(tester, DictionaryTab(loadWords: () async => [word]));
      expect(find.text('Nothing matches.'), findsNothing);
      expect(find.text('apple'), findsOneWidget);
    });

    testWidgets('a space after a title still finds the book, eink: $eink', (
      tester,
    ) async {
      const book = LibraryBook(
        id: 'book',
        title: 'Apple',
        author: 'Author',
        fileName: '',
        directory: '/tmp',
        chapterCount: 1,
      );
      await search(tester, LibraryScreen(loadBooks: () async => [book]));
      expect(find.textContaining('No books in this view'), findsNothing);
    });
  }
}
