import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:linguo/data/captured_word.dart';
import 'package:linguo/data/library_book.dart';
import 'package:linguo/screens/reader_screen.dart';
import 'package:linguo/services/book_content.dart';
import 'package:linguo/services/reader_pagination.dart';
import 'package:linguo/theme/app_theme.dart';
import 'package:linguo/widgets/reader/reader_controls.dart';

const book = LibraryBook(
  id: 'b1',
  title: 'The Old Man and the Sea',
  author: 'Ernest Hemingway',
  fileName: 'b1.epub',
  directory: '/tmp',
  chapterCount: 2,
);
const chapters = [
  BookChapter(
    title: 'First chapter',
    paragraphs: ['He fished alone in a skiff today. Another skiff passed.'],
  ),
  BookChapter(
    title: 'Second chapter',
    paragraphs: ['Tomorrow he would return to the sea.'],
  ),
];

Widget reader(List<CapturedWord> saved, {bool eink = false}) => MaterialApp(
  theme: buildAppTheme(eink: eink),
  builder: (context, child) => MediaQuery(
    data: MediaQuery.of(context).copyWith(disableAnimations: eink),
    child: child!,
  ),
  home: ReaderScreen(
    book: book,
    loadChapters: (_) async => chapters,
    loadWords: () async => saved,
    saveWord: (w) async => saved.add(w),
    removeWord: (w) async =>
        saved.removeWhere((entry) => entry.identity == w.identity),
  ),
);

Future<void> tapWord(WidgetTester tester, {bool last = false}) async {
  for (var i = 0; i < 3; i++) {
    final word = find.textRange.ofSubstring(
      'skiff',
      descendentOf: find.byType(PageView),
    );
    await tester.tapOnText(last ? word.last : word.first);
    await tester.pump(const Duration(milliseconds: 80));
  }
  await tester.pumpAndSettle();
}

void main() {
  for (final eink in [false, true]) {
    testWidgets(
      'reader options open below the button and lead to language settings (e-ink $eink)',
      (tester) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = const Size(360, 800);
        addTearDown(tester.view.resetDevicePixelRatio);
        addTearDown(tester.view.resetPhysicalSize);
        await tester.pumpWidget(reader([], eink: eink));
        await tester.pumpAndSettle();
        final trigger = find.byTooltip('Reader options');
        final triggerBottom = tester.getBottomLeft(trigger).dy;
        await tester.tap(trigger);
        await tester.pumpAndSettle();
        expect(
          tester.getTopLeft(find.text('Reader')).dy,
          greaterThan(triggerBottom),
        );
        final undo = tester.widget<MenuItemButton>(
          find.widgetWithText(MenuItemButton, 'Undo last saved word'),
        );
        expect(undo.onPressed, isNull);
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        expect(find.text('Reader'), findsNothing);
        await tester.tap(trigger);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Book language'));
        await tester.pumpAndSettle();
        expect(find.text('Reading in'), findsOneWidget);
        expect(find.text('Translate new words into'), findsNothing);
      },
    );
  }

  testWidgets(
    'saved marks survive reopening and reflow without marking repeats',
    (tester) async {
      final saved = <CapturedWord>[];
      await tester.pumpWidget(reader(saved));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Catch words'));
      await tester.pumpAndSettle();
      await tapWord(tester);
      expect(saved.single.readerOccurrence, isNotNull);
      List<TextSpan> marked() {
        final spans = <TextSpan>[];
        void visit(InlineSpan span) {
          if (span is TextSpan) {
            if (span.text == 'skiff' && span.style?.backgroundColor != null) {
              spans.add(span);
            }
            for (final child in span.children ?? <InlineSpan>[]) {
              visit(child);
            }
          }
        }

        for (final text in tester.widgetList<RichText>(
          find.descendant(
            of: find.byType(PageView),
            matching: find.byType(RichText),
          ),
        )) {
          visit(text.text);
        }
        return spans;
      }

      expect(marked(), hasLength(1));
      await tester.pumpWidget(const SizedBox());
      tester.view.physicalSize = const Size(600, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(reader(saved, eink: true));
      await tester.pumpAndSettle();
      expect(marked(), hasLength(1));
      expect(saved, hasLength(1));
      saved.clear();
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(reader(saved));
      await tester.pumpAndSettle();
      expect(marked(), isEmpty);
    },
  );
  testWidgets('triple-tap toggles a new word; options undo the last save', (
    tester,
  ) async {
    final saved = <CapturedWord>[];
    await tester.pumpWidget(reader(saved));
    await tester.pumpAndSettle();
    await tapWord(tester);
    expect(saved, isEmpty);
    await tester.tap(find.byTooltip('Catch words'));
    await tester.pumpAndSettle();
    await tapWord(tester);
    expect(saved, hasLength(1));
    await tapWord(tester);
    expect(saved, isEmpty);
    await tapWord(tester);
    expect(saved, hasLength(1));
    await tester.tap(find.byTooltip('Reader options'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Undo last saved word'));
    await tester.pumpAndSettle();
    expect(saved, isEmpty);
    expect(find.byType(SnackBar), findsNothing);
  });
  testWidgets(
    'e-ink page buttons jump immediately; capture and swipes still work',
    (tester) async {
      final saved = <CapturedWord>[];
      await tester.pumpWidget(reader(saved, eink: true));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Next page'));
      await tester.pump();
      expect(find.textContaining('2 of 2 ·'), findsOneWidget);
      expect(
        tester.widget<PageView>(find.byType(PageView)).controller!.page,
        1,
      );
      await tester.drag(find.byType(PageView), const Offset(700, 0));
      await tester.pumpAndSettle();
      expect(find.textContaining('1 of 2 ·'), findsOneWidget);
      await tester.tap(find.byTooltip('Catch words'));
      await tester.pumpAndSettle();
      await tapWord(tester);
      await tester.pumpAndSettle();
      expect(saved.single.word, 'skiff');
      final context = tester.element(find.byType(PageView));
      expect(bookTextStyle(context).color, Colors.black);
      expect(wordMarkColor(context), const Color(0xFFDDDDDD));
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets(
    'page taps do not turn pages or change fullscreen; toggles match',
    (tester) async {
      await tester.pumpWidget(reader([]));
      await tester.pumpAndSettle();
      final rect = tester.getRect(find.byType(PageView));
      for (final dx in [10.0, rect.width / 2, rect.width - 10]) {
        await tester.tapAt(Offset(rect.left + dx, rect.bottom - 20));
        await tester.pumpAndSettle();
        expect(find.textContaining('1 of 2 ·'), findsOneWidget);
        expect(find.byTooltip('Leave full screen'), findsNothing);
      }
      await tester.tap(find.byTooltip('Catch words'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Full screen'));
      await tester.pumpAndSettle();
      final toggles = tester
          .widgetList<ReaderToggle>(find.byType(ReaderToggle))
          .toList();
      expect(toggles.where((w) => w.active), hasLength(2));
      final buttons = tester
          .widgetList<IconButton>(
            find.byWidgetPredicate(
              (w) => w is IconButton && w.isSelected == true,
            ),
          )
          .toList();
      expect(buttons, hasLength(2));
      expect(
        buttons[0].style!.overlayColor!.resolve({WidgetState.hovered}),
        buttons[1].style!.overlayColor!.resolve({WidgetState.hovered}),
      );
      await tester.tap(find.byTooltip('Stop catching words'));
      await tester.pumpAndSettle();
      expect(find.byTooltip('Catch words'), findsOneWidget);
      await tester.tap(find.byTooltip('Leave full screen'));
      await tester.pumpAndSettle();
      expect(find.textContaining('1 of 2 ·'), findsOneWidget);
    },
  );
  testWidgets(
    'only the third tap saves; repeated words do not create extra marks',
    (tester) async {
      final saved = <CapturedWord>[];
      await tester.pumpWidget(reader(saved));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Catch words'));
      await tester.pumpAndSettle();
      expect(find.text('Word selection on · tap to save'), findsNothing);
      expect(find.text('Tap a word to save & translate'), findsNothing);
      expect(
        tester
            .widget<ReaderToggle>(
              find.byWidgetPredicate(
                (w) => w is ReaderToggle && w.icon == Icons.text_fields,
              ),
            )
            .active,
        isTrue,
      );
      for (var i = 0; i < 2; i++) {
        await tester.tapOnText(
          find.textRange
              .ofSubstring('skiff', descendentOf: find.byType(PageView))
              .first,
        );
        await tester.pump(const Duration(milliseconds: 80));
        expect(saved, isEmpty);
      }
      await tester.tapOnText(
        find.textRange
            .ofSubstring('skiff', descendentOf: find.byType(PageView))
            .first,
      );
      await tester.pumpAndSettle();
      expect(saved.single.word, 'skiff');
      expect(saved.single.sentence, 'He fished alone in a skiff today.');
      await tapWord(tester, last: true);
      await tester.pumpAndSettle();
      expect(saved, hasLength(1));
      expect(find.byType(SnackBar), findsNothing);
      final marked = <TextSpan>[];
      for (final rich in tester.widgetList<RichText>(find.byType(RichText))) {
        rich.text.visitChildren((span) {
          if (span is TextSpan &&
              span.text == 'skiff' &&
              span.style?.backgroundColor != null) {
            marked.add(span);
          }
          return true;
        });
      }
      expect(marked, hasLength(1));
    },
  );

  testWidgets(
    'horizontal swipes continue through chapter boundaries both ways',
    (tester) async {
      final saved = <CapturedWord>[];
      await tester.pumpWidget(reader(saved));
      await tester.pumpAndSettle();
      expect(find.textContaining('Chapter 1 of 2'), findsOneWidget);
      await tester.fling(find.byType(PageView), const Offset(-700, 0), 1200);
      await tester.pumpAndSettle();
      expect(find.textContaining('Chapter 2 of 2'), findsOneWidget);
      await tester.fling(find.byType(PageView), const Offset(700, 0), 1200);
      await tester.pumpAndSettle();
      expect(find.textContaining('Chapter 1 of 2'), findsOneWidget);
      expect(saved, isEmpty);
    },
  );

  testWidgets('swiping in capture mode does not save a word', (tester) async {
    final saved = <CapturedWord>[];
    await tester.pumpWidget(reader(saved));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Catch words'));
    await tester.pumpAndSettle();
    await tester.fling(find.byType(PageView), const Offset(-700, 0), 1200);
    await tester.pumpAndSettle();
    expect(find.textContaining('2 of 2 ·'), findsOneWidget);
    expect(saved, isEmpty);
  });

  test(
    'pagination preserves all text and locates an offset after resizing',
    () {
      final document = ReaderPagination([
        BookChapter(
          title: 'Long chapter',
          paragraphs: [
            List.filled(300, 'A small boat sailed across the sea.').join(' '),
          ],
        ),
      ]);
      const style = TextStyle(fontSize: 18, height: 1.7);
      final narrow = document.paginate(const Size(280, 500), style);
      final wide = document.paginate(const Size(700, 500), style);
      expect(narrow.map((p) => p.text).join(), document.texts.single);
      expect(wide.map((p) => p.text).join(), document.texts.single);
      final offset = narrow[2].offset;
      final newPage = wide[ReaderPagination.indexAt(wide, 0, offset)];
      expect(newPage.offset, lessThanOrEqualTo(offset));
      expect(newPage.offset + newPage.text.length, greaterThan(offset));
    },
  );
}
