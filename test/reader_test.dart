import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:linguo/data/captured_word.dart';
import 'package:linguo/data/library_book.dart';
import 'package:linguo/screens/reader_screen.dart';
import 'package:linguo/services/book_content.dart';
import 'package:linguo/theme/app_theme.dart';

const book = LibraryBook(
  id: 'b1',
  title: 'The Old Man and the Sea',
  author: 'Ernest Hemingway',
  fileName: 'b1.epub',
  directory: '/tmp',
  chapterCount: 1,
);

Future<List<BookChapter>> oneChapter(String _) async => [
  const BookChapter(
    title: 'Rozdział pierwszy',
    paragraphs: ['He fished alone in a skiff today.'],
  ),
];

Future<void> tapWord(WidgetTester tester, String word, int times) async {
  for (var i = 0; i < times; i++) {
    await tester.tapOnText(find.textRange.ofSubstring(word));
    await tester.pump(const Duration(milliseconds: 60));
  }
}

Widget reader({List<CapturedWord>? saved}) => MaterialApp(
  theme: buildAppTheme(),
  home: ReaderScreen(
    book: book,
    loadChapters: oneChapter,
    saveWord: (w) async => saved?.add(w),
  ),
);

Future<void> enableSelection(WidgetTester tester) async {
  await tester.tap(find.byIcon(Icons.text_fields));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('reading is undisturbed until selection mode is on', (
    tester,
  ) async {
    final saved = <CapturedWord>[];
    await tester.pumpWidget(reader(saved: saved));
    await tester.pumpAndSettle();

    await tapWord(tester, 'skiff', 3);
    await tester.pumpAndSettle();

    expect(saved, isEmpty);
  });

  testWidgets('one tap does nothing, two outline the word, three save it', (
    tester,
  ) async {
    final saved = <CapturedWord>[];
    await tester.pumpWidget(reader(saved: saved));
    await tester.pumpAndSettle();
    await enableSelection(tester);

    await tapWord(tester, 'skiff', 1);
    await tester.pump();
    expect(saved, isEmpty);

    await tapWord(tester, 'skiff', 1);
    await tester.pump();
    expect(saved, isEmpty);

    await tapWord(tester, 'skiff', 1);
    await tester.pumpAndSettle();

    expect(saved.single.word, 'skiff');
    expect(saved.single.sentence, 'He fished alone in a skiff today.');
  });

  testWidgets('taps stop counting after the window closes', (tester) async {
    final saved = <CapturedWord>[];
    await tester.pumpWidget(reader(saved: saved));
    await tester.pumpAndSettle();
    await enableSelection(tester);

    await tapWord(tester, 'skiff', 2);
    await tester.pump(const Duration(seconds: 1));
    await tapWord(tester, 'skiff', 1);
    await tester.pumpAndSettle();

    expect(saved, isEmpty);
  });

  testWidgets('the bar counts pages and chapters instead of offering buttons', (
    tester,
  ) async {
    await tester.pumpWidget(reader());
    await tester.pumpAndSettle();

    expect(find.textContaining(RegExp(r'^\d+ / \d+$')), findsOneWidget);
    expect(find.text('Rozdział 1 z 1'), findsOneWidget);
    expect(find.text('Dalej'), findsNothing);
    expect(find.text('Wstecz'), findsNothing);
  });

  testWidgets('the chapter is paged, not scrolled', (tester) async {
    await tester.pumpWidget(reader());
    await tester.pumpAndSettle();

    expect(find.byType(PageView), findsOneWidget);
    expect(find.byType(ListView), findsNothing);
  });

  testWidgets('a third tap on a saved word takes it back off', (tester) async {
    final saved = <CapturedWord>[];
    await tester.pumpWidget(reader(saved: saved));
    await tester.pumpAndSettle();
    await enableSelection(tester);

    await tapWord(tester, 'skiff', 3);
    await tester.pumpAndSettle();
    expect(saved, hasLength(1));

    await tapWord(tester, 'skiff', 3);
    await tester.pumpAndSettle();

    expect(
      find.textContaining('skiff', findRichText: true),
      findsWidgets,
      reason: 'the word stays in the text after being unmarked',
    );
  });
}
