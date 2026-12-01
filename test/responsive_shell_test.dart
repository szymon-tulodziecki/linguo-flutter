import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:linguo/app/app_shell.dart';
import 'package:linguo/data/library_book.dart';
import 'package:linguo/theme/app_theme.dart';
import 'package:linguo/widgets/editorial_masthead.dart';
import 'package:linguo/widgets/language_picker.dart';
import 'package:linguo/widgets/sets/collection_welcome.dart';
import 'package:linguo/widgets/catalog_search.dart';

const book = LibraryBook(
  id: 'preview',
  title: 'The Unbearable Lightness of Being',
  author: 'Milan Kundera',
  fileName: 'book.epub',
  directory: '/tmp',
  chapterCount: 20,
  lastChapter: 6,
);

void main() {
  for (final size in [const Size(320, 740), const Size(1200, 900)]) {
    testWidgets('reading and navigation fit at ${size.width}', (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MaterialApp(
          theme: buildAppTheme(),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(1.3)),
            child: child!,
          ),
          home: AppShell(
            loadBooks: () async => [book],
            loadWords: () async => [],
          ),
        ),
      );
      await tester.pumpAndSettle();
      final language = tester.getRect(find.byType(LanguageButton));
      final account = tester.getRect(find.byTooltip('Account'));
      final homeList = tester.widget<ListView>(find.byType(ListView).first);
      final homeFirst =
          (homeList.childrenDelegate as SliverChildListDelegate).children.first;
      final contentTop = tester.getTopLeft(find.byWidget(homeFirst)).dy;
      for (final (label, start) in [
        ('Library', find.byType(EditorialMasthead)),
        ('Learning', find.text('Choose an activity')),
        (
          'Sets',
          size.width >= 900
              ? find.byType(CollectionWelcome)
              : find.byType(CatalogSearch),
        ),
      ]) {
        await tester.tap(find.text(label).last);
        await tester.pumpAndSettle();
        expect(tester.getRect(find.byType(LanguageButton)), language);
        expect(tester.getRect(find.byTooltip('Account')), account);
        expect(tester.getTopLeft(start).dy, contentTop);
      }
      await tester.tap(find.text('Home').last);
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('Resume'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      expect(find.text('Resume'), findsOneWidget);
      expect(
        find.byType(NavigationRail),
        size.width >= 900 ? findsOneWidget : findsNothing,
      );

      await tester.tap(find.text('Library').last);
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text(book.title),
        200,
        scrollable: find
            .byWidgetPredicate(
              (widget) =>
                  widget is Scrollable &&
                  widget.axisDirection == AxisDirection.down,
            )
            .last,
      );
      expect(find.text(book.title), findsOneWidget);

      await tester.tap(find.text('Learning').last);
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('Typing'),
        200,
        scrollable: find.byType(Scrollable).last,
      );
      expect(find.text('Typing'), findsOneWidget);
    });
  }
}
