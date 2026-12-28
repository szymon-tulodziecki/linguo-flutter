import 'package:flutter_test/flutter_test.dart';
import 'package:linguo/data/library_book.dart';
import 'package:linguo/screens/reader_screen.dart';
import 'package:linguo/services/book_content.dart';
import 'package:linguo/theme/app_theme.dart';
import 'package:material_ui/material_ui.dart';

Widget _reader({required bool eink}) => MaterialApp(
  theme: buildAppTheme(eink: eink),
  builder: (context, child) => MediaQuery(
    data: MediaQuery.of(context).copyWith(disableAnimations: eink),
    child: child!,
  ),
  home: ReaderScreen(
    book: const LibraryBook(
      id: 'fullscreen',
      title: 'Full screen test',
      author: '',
      fileName: '',
      directory: '/tmp',
      chapterCount: 2,
    ),
    loadChapters: (_) async => const [
      BookChapter(title: 'One', paragraphs: ['He fished alone.']),
      BookChapter(title: 'Two', paragraphs: ['He returned to the sea.']),
    ],
    loadWords: () async => [],
    saveWord: (_) async {},
  ),
);

Future<void> _openFullscreen(WidgetTester tester, {required bool eink}) async {
  await tester.pumpWidget(_reader(eink: eink));
  await tester.pumpAndSettle();
  await tester.tap(find.byTooltip('Full screen'));
  await tester.pumpAndSettle();
  expect(find.byTooltip('Leave full screen'), findsOneWidget);
}

void main() {
  testWidgets('e-ink full screen turns pages with the footer arrows', (
    tester,
  ) async {
    await _openFullscreen(tester, eink: true);
    expect(find.byType(AppBar), findsNothing);
    expect(find.textContaining('1 of 2 ·'), findsOneWidget);
    await tester.tap(find.byTooltip('Next page'));
    await tester.pumpAndSettle();
    expect(find.textContaining('2 of 2 ·'), findsOneWidget);
    await tester.tap(find.byTooltip('Previous page'));
    await tester.pumpAndSettle();
    expect(find.textContaining('1 of 2 ·'), findsOneWidget);
  });

  testWidgets('full screen without e-ink keeps the footer hidden', (
    tester,
  ) async {
    await _openFullscreen(tester, eink: false);
    expect(find.byTooltip('Next page'), findsNothing);
    expect(find.byTooltip('Previous page'), findsNothing);
  });
}
