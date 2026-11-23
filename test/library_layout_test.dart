import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:linguo/data/library_book.dart';
import 'package:linguo/screens/library_screen.dart';
import 'package:linguo/theme/app_theme.dart';

const book = LibraryBook(
  id: 'book',
  title: 'The Secret Garden',
  author: 'Frances Hodgson Burnett',
  fileName: 'garden.epub',
  directory: '/tmp',
  chapterCount: 24,
  lastChapter: 4,
);

void main() {
  for (final (size, eink) in [
    (const Size(320, 740), false),
    (const Size(900, 900), false),
    (const Size(571.7, 772.3), true),
  ]) {
    testWidgets('library header and shelf fit at $size with e-ink $eink', (
      tester,
    ) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        MaterialApp(
          theme: buildAppTheme(eink: eink),
          home: LibraryScreen(loadBooks: () async => [book]),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Your reading shelf.'), findsOneWidget);
      expect(find.text('SHELF'), findsOneWidget);
      expect(
        find.image(
          AssetImage(
            'assets/illustrations/library-philosopher${eink ? '-eink' : ''}.png',
          ),
        ),
        findsOneWidget,
      );
      final clip = tester.widget<ClipRRect>(
        find.byKey(const Key('library-hero-art')),
      );
      expect(clip.borderRadius, isNot(BorderRadius.zero));
      expect(tester.takeException(), isNull);
    });
  }

  for (final eink in [false, true]) {
    testWidgets('empty shelf shows one reachable import action (e-ink $eink)', (
      tester,
    ) async {
      tester.view.physicalSize = eink
          ? const Size(571.7, 772.3)
          : const Size(320, 740);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        MaterialApp(
          theme: buildAppTheme(eink: eink),
          home: LibraryScreen(loadBooks: () async => []),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Your reading shelf.'), findsOneWidget);
      expect(find.text('Add EPUB').hitTestable(), findsOneWidget);
      expect(find.byKey(const Key('library-hero-art')), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
