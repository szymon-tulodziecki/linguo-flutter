import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:linguo/data/library_book.dart';
import 'package:linguo/data/study_activity.dart';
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

Widget _home(Widget child, {required bool eink, bool compact = false}) =>
    MaterialApp(
      theme: buildAppTheme(eink: eink, compact: compact),
      home: Scaffold(
        body: Padding(padding: const EdgeInsets.all(20), child: child),
      ),
    );

const _longTitle = LibraryBook(
  id: 'long',
  title: 'The Adventures of Sherlock Holmes',
  author: 'Arthur Conan Doyle',
  fileName: 'long.epub',
  directory: '/tmp',
  chapterCount: 14,
);

void main() {
  setUpAll(() async {
    for (final name in ['Nunito', 'Literata', 'IBMPlexMono']) {
      await (FontLoader(
        name,
      )..addFont(rootBundle.load('assets/fonts/$name-Regular.ttf'))).load();
    }
  });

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
      final cover = tester.getRect(find.byType(BookCover));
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

  for (final compact in [false, true]) {
    for (final width in [320.0, 412.0, 564.0, 571.0, 640.0]) {
      for (final scale in [0.85, 1.0, 1.3]) {
        testWidgets('Resume stays inside the stacked card at $width wide, '
            'scale $scale, compact $compact', (tester) async {
          tester.view.physicalSize = Size(width, 900);
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.reset);
          for (final book in [_book, _longTitle]) {
            await tester.pumpWidget(
              _home(
                MediaQuery(
                  data: MediaQueryData(
                    size: Size(width, 900),
                    textScaler: TextScaler.linear(scale),
                  ),
                  child: Align(
                    alignment: Alignment.topCenter,
                    child: FeaturedReadingCard(
                      book: book,
                      stacked: true,
                      onRead: () {},
                      onLibrary: () {},
                    ),
                  ),
                ),
                eink: true,
                compact: compact,
              ),
            );
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull);
            final margin = compact ? 12 : 18;
            final card = tester.getRect(find.byType(FeaturedReadingCard));
            final resume = tester.getRect(find.byType(FilledButton));
            expect(resume.bottom, lessThanOrEqualTo(card.bottom - margin));
            expect(resume.right, lessThanOrEqualTo(card.right - margin));
            if (compact) expect(resume.height, greaterThanOrEqualTo(48));
            final cover = tester.getRect(find.byType(BookCover));
            expect(cover.height, closeTo(card.height - margin * 2, 2));
            expect(cover.width, lessThanOrEqualTo(cover.height * 2 / 3 + .1));
          }
        });
      }
    }
  }

  final days = [
    for (var day = 1; day <= 31; day++)
      ActivityDay(
        date: DateTime(2026, 12, day),
        read: day.isEven,
        practised: day % 3 == 0 ? 4 : 0,
      ),
  ];

  for (final eink in [false, true]) {
    testWidgets('the calendar marks days with activity icons '
        '(e-ink: $eink)', (tester) async {
      await tester.pumpWidget(
        _home(
          ActivityCalendar(days: days, today: DateTime(2026, 12, 14)),
          eink: eink,
        ),
      );
      final folder = eink ? 'eink' : 'color';
      final icons = tester
          .widgetList<SvgPicture>(find.byType(SvgPicture))
          .map((icon) => (icon.bytesLoader as SvgAssetLoader).assetName)
          .toList();
      expect(icons, isNotEmpty);
      expect(icons, everyElement(contains('/activity/$folder/')));
      expect(find.text('READ'), findsOneWidget);
      expect(find.text('PRACTICE'), findsOneWidget);
      expect(find.text('PLANNED'), findsOneWidget);
    });
  }
}
