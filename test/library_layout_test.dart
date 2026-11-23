import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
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

  testWidgets('empty phone library keeps its import action reachable', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 740);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(),
        home: LibraryScreen(loadBooks: () async => []),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Add your first EPUB.'), findsOneWidget);
    expect(find.text('Add EPUB'), findsOneWidget);
    expect(find.text('EPUB files stay on this device.'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.byKey(const Key('empty-library-art')),
      220,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.byKey(const Key('empty-library-art')), findsOneWidget);
    expect(find.byKey(const Key('empty-library-frame')), findsOneWidget);
    expect(
      find.image(
        const AssetImage('assets/illustrations/empty-library-theatre.webp'),
      ),
      findsOneWidget,
    );
    final frame = tester.widget<SvgPicture>(
      find.byKey(const Key('empty-library-frame')),
    );
    expect(
      (frame.bytesLoader as SvgAssetLoader).assetName,
      'assets/illustrations/empty-library-frame.svg',
    );
    expect(find.text('The stage is waiting.'), findsOneWidget);
    expect(find.byKey(const Key('empty-shelf-mark')), findsNothing);
    expect(find.byIcon(Icons.menu_book_rounded), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('empty e-ink library uses its monochrome theatre artwork', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(571.7, 772.3);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(eink: true),
        home: LibraryScreen(loadBooks: () async => []),
      ),
    );
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.byKey(const Key('empty-library-art')),
      220,
      scrollable: find.byType(Scrollable).first,
    );
    final art = tester.widget<SvgPicture>(
      find.byKey(const Key('empty-library-art')),
    );
    expect(
      (art.bytesLoader as SvgAssetLoader).assetName,
      'assets/illustrations/empty-library-theatre-eink.svg',
    );
    expect(tester.takeException(), isNull);
  });
}
