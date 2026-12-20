import 'dart:io';
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:linguo/app/app_shell.dart';
import 'package:linguo/data/captured_word.dart';
import 'package:linguo/data/library_book.dart';
import 'package:linguo/theme/app_theme.dart';
import 'package:linguo/widgets/home/activity_calendar.dart';
import 'package:linguo/widgets/home/tablet_dashboard.dart';
import 'package:linguo/widgets/library/shelf_book_card.dart';
import 'package:linguo/widgets/sets/collection_tile.dart';

final List<LibraryBook> books = [
  for (final (i, title) in [
    'The Secret Garden',
    'Pride and Prejudice',
    'The Time Machine',
    'A Room of One’s Own',
  ].indexed)
    LibraryBook(
      id: '$i',
      title: title,
      author: [
        'Frances Hodgson Burnett',
        'Jane Austen',
        'H. G. Wells',
        'Virginia Woolf',
      ][i],
      fileName: '$i.epub',
      directory: '/tmp',
      chapterCount: 20,
      lastChapter: i * 2,
      lastOpenedAt: i == 0 ? DateTime(2026, 11, 20) : null,
    ),
];
final List<CapturedWord> words = [
  for (var i = 0; i < 40; i++)
    CapturedWord(
      word: 'word$i',
      sentence: '',
      translation: 'translation$i',
      bookId: '${i % 4}',
      bookTitle: books[i % 4].title,
      addedAt: DateTime(2026),
      due: DateTime(2026),
      lastReview: i == 0 ? DateTime(2026, 11, 20) : null,
    ),
];

void main() {
  setUpAll(() async {
    for (final name in ['Nunito', 'Literata', 'IBMPlexMono']) {
      await (FontLoader(
        name,
      )..addFont(rootBundle.load('assets/fonts/$name-Regular.ttf'))).load();
    }
    await (FontLoader(
      'MaterialIcons',
    )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
  });

  for (final size in [
    const Size(1280, 800),
    const Size(800, 1280),
    const Size(960, 600),
  ]) {
    for (final scale in [1.0, 1.3]) {
      testWidgets(
        'tablet layout $size at scale $scale keeps real content reachable',
        (tester) async {
          tester.view.physicalSize = size;
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);
          final boundary = GlobalKey();
          await tester.pumpWidget(
            RepaintBoundary(
              key: boundary,
              child: MaterialApp(
                debugShowCheckedModeBanner: false,
                theme: buildAppTheme(),
                builder: (context, child) => MediaQuery(
                  data: MediaQuery.of(context)
                      .copyWith(textScaler: TextScaler.linear(scale)),
                  child: child!,
                ),
                home: AppShell(
                  loadBooks: () async => books,
                  loadWords: () async => words,
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          expect(find.byType(TabletDashboard), findsOneWidget);
          expect(
            find.image(
              const AssetImage('assets/illustrations/home-reading-nook.png'),
            ),
            findsOneWidget,
          );
          if (scale == 1) {
            expect(find.text('Resume').hitTestable(), findsOneWidget);
          }
          final homeScroll = find.descendant(
            of: find.byType(TabletDashboard),
            matching: find.byType(Scrollable),
          );
          await tester.scrollUntilVisible(
            find.byType(ActivityCalendar),
            300,
            scrollable: homeScroll,
          );
          expect(
            find.text(
              const DefaultMaterialLocalizations().formatMonthYear(
                DateTime.now(),
              ),
            ),
            findsOneWidget,
          );
          await tester.scrollUntilVisible(
            find.text('From the page to memory'),
            300,
            scrollable: homeScroll,
          );
          expect(find.text('From the page to memory'), findsOneWidget);
          expect(find.text('Learn your way'), findsNothing);
          for (final tab in ['Home', 'Library', 'Learning', 'Sets']) {
            if (tab != 'Home') await tester.tap(find.text(tab).last);
            await tester.pumpAndSettle();
            if (tab == 'Library') {
              final tiles = find.byType(ShelfBookCard);
              expect(tiles, findsWidgets);
              final first = tester.getRect(tiles.at(0));
              final second = tester.getRect(tiles.at(1));
              expect(first.top, second.top);
              expect(first.right, lessThan(second.left));
              expect(find.text(books.last.title).hitTestable(), findsOneWidget);
            }
            if (tab == 'Learning') {
              expect(find.text('Typing').hitTestable(), findsOneWidget);
              expect(find.text('Quiz').hitTestable(), findsOneWidget);
              expect(find.byType(CollectionTile), findsNothing);
            }
            if (tab == 'Sets') {
              final tiles = find.byType(CollectionTile);
              expect(tiles, findsWidgets);
              expect(
                tester.getRect(tiles.first).top,
                lessThan(tester.getRect(tiles.at(1)).top),
              );
            }
            if (const bool.fromEnvironment('WRITE_TABLET_PREVIEWS') &&
                size.width == 1280 &&
                scale == 1) {
              await tester.runAsync(() async {
                for (final element in find.byType(Image).evaluate()) {
                  await precacheImage((element.widget as Image).image, element);
                }
              });
              await tester.pumpAndSettle();
              await tester.runAsync(() async {
                final image =
                    await (boundary.currentContext!.findRenderObject()!
                            as RenderRepaintBoundary)
                        .toImage();
                final data = await image.toByteData(
                  format: ui.ImageByteFormat.png,
                );
                await File('/tmp/linguo-tablet-new-${tab.toLowerCase()}.png')
                    .writeAsBytes(data!.buffer.asUint8List());
                image.dispose();
              });
            }
            expect(tester.takeException(), isNull);
          }
        },
      );
    }
  }
}
