import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:linguo/data/library_book.dart';
import 'package:linguo/screens/library_screen.dart';
import 'package:linguo/theme/app_theme.dart';
import 'package:linguo/services/library_service.dart';
import 'package:linguo/widgets/editorial_masthead.dart';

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
    testWidgets(
      'first import keeps the action in the header and search below it at $size',
      (tester) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        var books = <LibraryBook>[];
        await tester.pumpWidget(
          MaterialApp(
            theme: buildAppTheme(eink: eink),
            home: LibraryScreen(loadBooks: () async => books),
          ),
        );
        await tester.pumpAndSettle();
        final header = find.byType(EditorialMasthead);
        final add = find.descendant(
          of: header,
          matching: find.text('Add EPUB'),
        );
        expect(add.hitTestable(), findsOneWidget);
        final initialHeader = tester.getRect(header);
        books = [book];
        LibraryService.revision.value++;
        await tester.pumpAndSettle();
        expect(add.hitTestable(), findsOneWidget);
        expect(find.text('Add EPUB'), findsOneWidget);
        expect(tester.getRect(header).width, initialHeader.width);
        final search = find.byType(TextField);
        expect(
          tester.getTopLeft(search).dy,
          greaterThanOrEqualTo(tester.getBottomLeft(header).dy),
        );
        await tester.enterText(search, 'missing title');
        await tester.pumpAndSettle();
        expect(find.text('0 shown'), findsOneWidget);
      },
    );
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
