import 'package:flutter_test/flutter_test.dart';
import 'package:linguo/data/library_book.dart';
import 'package:linguo/theme/app_theme.dart';
import 'package:linguo/widgets/home/activity_calendar.dart';
import 'package:linguo/widgets/home/featured_reading_card.dart';
import 'package:linguo/widgets/library/book_cover.dart';
import 'package:material_ui/material_ui.dart';

const _book = LibraryBook(
  id: 'book',
  title: 'The Picture of the Year 2000',
  author: 'Jennifer Bassett',
  fileName: 'book.epub',
  directory: '/tmp',
  chapterCount: 3,
);

Widget _home(Widget child, {required bool eink}) => MaterialApp(
  theme: buildAppTheme(eink: eink),
  home: Scaffold(
    body: Padding(padding: const EdgeInsets.all(20), child: child),
  ),
);

void main() {
  for (final eink in [false, true]) {
    testWidgets('the stacked reading card fills its height with the cover '
        '(e-ink: $eink)', (tester) async {
      tester.view.physicalSize = const Size(560, 700);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        _home(
          Align(
            alignment: Alignment.topCenter,
            child: FeaturedReadingCard(
              book: _book,
              stacked: true,
              onRead: () {},
              onLibrary: () {},
            ),
          ),
          eink: eink,
        ),
      );
      await tester.pumpAndSettle();

      final card = tester.getRect(find.byType(FeaturedReadingCard));
      final cover = tester.getRect(
        find.ancestor(
          of: find.byType(BookCover),
          matching: find.byType(AspectRatio),
        ),
      );
      final resume = tester.getRect(find.byType(FilledButton));
      expect(cover.height, closeTo(card.height - 36, 2));
      expect(resume.left, greaterThan(cover.right));
      expect(resume.width, lessThan(card.width / 2));
      expect(resume.height, lessThanOrEqualTo(40));
      final style = tester
          .widget<FilledButton>(find.byType(FilledButton))
          .style;
      if (eink) {
        expect(style?.backgroundColor?.resolve({}), Colors.black);
      }
      expect(tester.takeException(), isNull);
    });
  }

  final today = DateTime(2026, 12, 14);
  final days = [
    for (var offset = 13; offset >= 0; offset--)
      ActivityDay(
        date: today.subtract(Duration(days: offset)),
        read: offset.isEven,
        learned: offset % 3 == 0,
      ),
  ];

  testWidgets('the colour calendar shows activity without a key or dots', (
    tester,
  ) async {
    await tester.pumpWidget(_home(ActivityCalendar(days: days), eink: false));
    expect(find.text('READ'), findsNothing);
    expect(find.text('PRACTICE'), findsNothing);
    expect(find.bySemanticsLabel(RegExp('reading complete')), findsWidgets);
  });

  testWidgets('the e-ink calendar keeps its read and practice key', (
    tester,
  ) async {
    await tester.pumpWidget(_home(ActivityCalendar(days: days), eink: true));
    expect(find.text('READ'), findsOneWidget);
    expect(find.text('PRACTICE'), findsOneWidget);
  });
}
