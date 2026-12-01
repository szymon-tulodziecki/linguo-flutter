import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:linguo/app/app_shell.dart';
import 'package:linguo/data/captured_word.dart';
import 'package:linguo/data/library_book.dart';
import 'package:linguo/screens/collection_screen.dart';
import 'package:linguo/screens/dictionary_tab.dart';
import 'package:linguo/theme/app_theme.dart';
import 'package:linguo/widgets/home/activity_calendar.dart';
import 'package:linguo/widgets/home/featured_reading_card.dart';
import 'package:linguo/widgets/home/tablet_dashboard.dart';
import 'package:linguo/widgets/library/library_book_card.dart';
import 'package:linguo/widgets/learning/study_mode_tile.dart';
import 'package:linguo/widgets/paged_items.dart';
import 'package:linguo/widgets/sets/collection_tile.dart';

List<LibraryBook> books(int count) => List.generate(
  count,
  (i) => LibraryBook(
    id: '$i',
    title: 'Book $i with a longer title',
    author: 'An author',
    fileName: '$i.epub',
    directory: '/tmp',
    chapterCount: 12,
  ),
);

List<CapturedWord> words(int count) => List.generate(
  count,
  (i) => CapturedWord(
    word: 'word$i',
    sentence: '',
    translation: 'słowo$i',
    bookId: '$i',
    bookTitle: 'Book $i with a longer title',
    addedAt: DateTime(2026),
    due: DateTime(2026),
  ),
);

void main() {
  setUpAll(() async {
    for (final family in ['Nunito', 'Literata', 'IBMPlexMono']) {
      await (FontLoader(
        family,
      )..addFont(rootBundle.load('assets/fonts/$family-Regular.ttf'))).load();
    }
  });
  Future<void> shell(
    WidgetTester tester, {
    int count = 12,
    double scale = .85,
  }) async {
    tester.view.physicalSize = const Size(1072 / 1.875, 1448 / 1.875);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(eink: true, compact: true),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(scale)),
          child: child!,
        ),
        home: AppShell(
          loadBooks: () async => books(count),
          loadWords: () async => words(count),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  void noVerticalScrolling(WidgetTester tester, [String location = 'Home']) {
    for (final scrollable in tester.stateList<ScrollableState>(
      find.byType(Scrollable),
    )) {
      if (scrollable.widget.axisDirection == AxisDirection.down) {
        expect(
          scrollable.position.maxScrollExtent,
          0,
          reason:
              '$location ${scrollable.context.describeOwnershipChain("scroll")}',
        );
      }
    }
  }

  testWidgets(
    'sets inside a book and their word lists use whole pages on Onyx',
    (tester) async {
      await shell(tester);
      final vocabulary = List.generate(
        45,
        (i) => CapturedWord(
          word: 'word$i',
          sentence: '',
          translation: 'słowo$i',
          bookId: 'one',
          bookTitle: 'One book',
          addedAt: DateTime(2026),
          due: DateTime(2026),
        ),
      );
      Widget app(Widget child) => MaterialApp(
        theme: buildAppTheme(eink: true, compact: true),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: const TextScaler.linear(.85)),
          child: child!,
        ),
        home: child,
      );
      await tester.pumpWidget(
        app(
          CollectionScreen(
            id: 'one|en|pl',
            title: 'One book',
            loadWords: () async => vocabulary,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Set 1'), findsOneWidget);
      expect(find.text('Learn this set').hitTestable(), findsOneWidget);
      noVerticalScrolling(tester, 'Collection');
      await tester.tap(find.byTooltip('Next page'));
      await tester.pumpAndSettle();
      expect(find.text('Set 2'), findsOneWidget);
      await tester.tap(find.text('Words in this set'));
      await tester.pumpAndSettle();
      final dialog = find.byType(AlertDialog);
      expect(dialog, findsOneWidget);
      expect(
        find.descendant(of: dialog, matching: find.byTooltip('Next page')),
        findsOneWidget,
      );
      noVerticalScrolling(tester, 'Words in set');
      await tester.tap(find.text('Close'));
      await tester.pumpAndSettle();
      await tester.pumpWidget(
        app(DictionaryTab(loadWords: () async => vocabulary)),
      );
      await tester.pumpAndSettle();
      noVerticalScrolling(tester, 'Dictionary');
      expect(find.byTooltip('Next page').hitTestable(), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  for (final scale in [.85, 1.3]) {
    testWidgets('Onyx home and whole-row pages fit at text scale $scale', (
      tester,
    ) async {
      await shell(tester, scale: scale);
      expect(find.byType(TabletDashboard), findsOneWidget);
      expect(find.text('A quiet place\nfor another world.'), findsOneWidget);
      final homeImages = tester.widgetList<Image>(
        find.descendant(
          of: find.byType(TabletDashboard),
          matching: find.byType(Image),
        ),
      );
      expect(homeImages, isNotEmpty);
      for (final image in homeImages) {
        expect(image.fit, isNot(BoxFit.fill));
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
          const DefaultMaterialLocalizations().formatMonthYear(DateTime.now()),
        ),
        findsOneWidget,
      );
      await tester.scrollUntilVisible(
        find.text('From the page to memory'),
        300,
        scrollable: homeScroll,
      );
      expect(find.text('word_'), findsOneWidget);
      expect(find.text('Flashcards'), findsOneWidget);
      expect(find.text('Your collections'), findsOneWidget);

      for (final tab in ['Library', 'Learning', 'Sets']) {
        await tester.tap(find.text(tab).last);
        await tester.pumpAndSettle();
        if (tab == 'Learning') {
          expect(
            find.widgetWithText(StudyModeTile, 'Flashcards').hitTestable(),
            findsOneWidget,
          );
          expect(
            find.widgetWithText(StudyModeTile, 'Quiz').hitTestable(),
            findsOneWidget,
          );
          noVerticalScrolling(tester, tab);
          continue;
        }
        final tile = tab == 'Library'
            ? find.byType(LibraryBookCard)
            : find.byType(CollectionTile);
        expect(tile, findsWidgets);
        noVerticalScrolling(tester, tab);
        final page = tester.getRect(find.byType(PagedItems));
        final next = tester.getRect(find.byTooltip('Next page'));
        for (final element in tile.evaluate()) {
          final rect = tester.getRect(find.byWidget(element.widget));
          expect(rect.top, greaterThanOrEqualTo(page.top));
          expect(rect.bottom, lessThanOrEqualTo(next.top));
        }
        final firstTitles = tester
            .widgetList<Text>(
              find.descendant(of: tile, matching: find.byType(Text)),
            )
            .map((w) => w.data)
            .toList();
        await tester.tap(find.byTooltip('Next page'));
        await tester.pump();
        final secondTitles = tester
            .widgetList<Text>(
              find.descendant(of: tile, matching: find.byType(Text)),
            )
            .map((w) => w.data)
            .toList();
        expect(secondTitles, isNot(firstTitles));
        await tester.tap(find.byTooltip('Previous page'));
        await tester.pump();
        expect(
          tester
              .widgetList<Text>(
                find.descendant(of: tile, matching: find.byType(Text)),
              )
              .map((w) => w.data)
              .toList(),
          firstTitles,
        );
        expect(tester.takeException(), isNull);
      }
    });
  }

  testWidgets('empty Onyx home fits and Open library is content-width', (
    tester,
  ) async {
    await shell(tester, count: 0);
    expect(find.text('Bring your first\nbook to the shelf.'), findsOneWidget);
    final homeScroll = find.descendant(
      of: find.byType(TabletDashboard),
      matching: find.byType(Scrollable),
    );
    await tester.scrollUntilVisible(
      find.text('Add EPUB'),
      250,
      scrollable: homeScroll,
    );
    await Scrollable.ensureVisible(
      tester.element(find.text('Add EPUB')),
      alignment: .5,
      duration: Duration.zero,
    );
    await tester.pumpAndSettle();
    expect(find.text('Add EPUB').hitTestable(), findsOneWidget);
    final startCard = tester.getRect(find.byType(FeaturedReadingCard));
    final calendar = tester.getRect(find.byType(ActivityCalendar));
    expect(calendar.top - startCard.bottom, lessThan(32));
    await tester.tap(find.text('Learning').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Typing'));
    await tester.pumpAndSettle();
    final button = find.widgetWithText(FilledButton, 'Open library');
    expect(button.hitTestable(), findsOneWidget);
    expect(tester.getSize(button).width, lessThan(240));
    noVerticalScrolling(tester);
    expect(tester.takeException(), isNull);
  });

  testWidgets('filtering a later page resets to the first matching book', (
    tester,
  ) async {
    await shell(tester);
    await tester.tap(find.text('Library').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Next page'));
    await tester.pump();
    await tester.enterText(find.byType(TextField), 'Book 0');
    await tester.pumpAndSettle();
    expect(find.text('Book 0 with a longer title'), findsOneWidget);
    expect(find.byTooltip('Next page'), findsNothing);
  });
}
