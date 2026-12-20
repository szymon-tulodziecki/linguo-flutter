import 'package:material_ui/material_ui.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:linguo/app/linguo_app.dart';
import 'package:linguo/data/captured_word.dart';
import 'package:linguo/data/library_book.dart';
import 'package:linguo/screens/flashcards_tab.dart';
import 'package:linguo/screens/typing_review_screen.dart';
import 'package:linguo/services/study_preferences.dart';
import 'package:linguo/theme/app_theme.dart';
import 'package:linguo/widgets/home/activity_calendar.dart';
import 'package:linguo/data/study_activity.dart';
import 'package:linguo/data/study_plan.dart';
import 'package:linguo/widgets/sets/collection_tile.dart';
import 'package:linguo/widgets/sets/set_catalog_rows.dart';

Widget app(Widget home, {double scale = 1}) => MaterialApp(
  theme: buildAppTheme(eink: true),
  builder: (context, child) => MediaQuery(
    data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale)),
    child: child!,
  ),
  home: home,
);

void onyx(WidgetTester tester, {double keyboard = 0}) {
  tester.view.physicalSize = const Size(572, 772);
  tester.view.devicePixelRatio = 1;
  tester.view.viewInsets = FakeViewPadding(bottom: keyboard);
  addTearDown(tester.view.reset);
}

CapturedWord word(int index) => CapturedWord(
  word: 'word$index',
  translation: 'gdziekolwiek$index',
  sentence: '',
  bookId: 'book${index ~/ 25}',
  bookTitle: 'Book ${index ~/ 25}',
  addedAt: DateTime(2026, 1, 1, 0, index),
  due: DateTime(2026),
);

void main() {
  for (final scale in [0.85, 1.3]) {
    testWidgets('typing fits above the keyboard without scrolling at $scale', (
      tester,
    ) async {
      onyx(tester, keyboard: 320);
      await tester.pumpWidget(
        app(
          TypingReviewScreen(
            loadDue: () async => [word(0)],
            saveReview: (_) async {},
            requireCorrection: true,
          ),
          scale: scale,
        ),
      );
      await tester.pumpAndSettle();
      final scroll = tester.state<ScrollableState>(
        find
            .descendant(
              of: find.byType(SingleChildScrollView),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      expect(scroll.position.maxScrollExtent, 0);
      expect(find.text('gdziekolwiek0').hitTestable(), findsOneWidget);
      expect(find.byType(TextField).hitTestable(), findsOneWidget);
      final button = tester.getRect(find.byType(FilledButton));
      expect(button.bottom, lessThanOrEqualTo(772 - 320));
      expect(button.height, greaterThanOrEqualTo(48));
      expect(tester.getSize(find.byType(AppBar)).height, 52);
    });

    testWidgets('the set picker uses the Sets catalogue rows at $scale', (
      tester,
    ) async {
      onyx(tester);
      await tester.pumpWidget(
        app(
          FlashcardsTab(
            loadWords: () async => [for (var i = 0; i < 50; i++) word(i)],
            loadBooks: () async => [],
          ),
          scale: scale,
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Typing').first);
      await tester.pumpAndSettle();
      expect(find.byType(CollectionTile), findsNWidgets(2));
      expect(find.byType(SetTile), findsOneWidget);
      await tester.tap(find.text('Book 0'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.byType(SetTile), findsNWidgets(3));
      expect(find.byTooltip('Collection options'), findsNothing);
      final rows = find.byType(SetTile);
      expect(
        tester.getTopLeft(rows.last).dy - tester.getTopLeft(rows.at(1)).dy,
        moreOrLessEquals(
          setCatalogRowExtent * (scale < 1 ? 1 : scale),
          epsilon: .1,
        ),
      );
    });
  }

  testWidgets('e-ink calendar marks each activity', (tester) async {
    onyx(tester);
    final planned = PlannedDay(DateTime(2026, 12, 4), [word(1)]);
    await tester.pumpWidget(
      app(
        Scaffold(
          body: SingleChildScrollView(
            child: ActivityCalendar(
              today: DateTime(2026, 12, 4),
              days: [
                for (var day = 1; day <= 31; day++)
                  ActivityDay(
                    date: DateTime(2026, 12, day),
                    read: day == 1 || day == 3,
                    practised: day >= 2 && day <= 4 ? 1 : 0,
                    planned: day == 4 ? planned : null,
                  ),
              ],
            ),
          ),
        ),
        scale: 1.3,
      ),
    );
    String asset(SvgPicture picture) =>
        (picture.bytesLoader as SvgAssetLoader).assetName.split('/').last;
    List<String> icons(String label) => tester
        .widgetList<SvgPicture>(
          find.descendant(
            of: find.byWidgetPredicate(
              (widget) =>
                  widget is Semantics &&
                  (widget.properties.label?.startsWith(label) ?? false),
            ),
            matching: find.byType(SvgPicture),
          ),
        )
        .map(asset)
        .toList();
    expect(icons('1, '), ['reading.svg']);
    expect(icons('2, '), ['vocabulary.svg']);
    expect(icons('3, '), ['reading_vocabulary.svg']);
    expect(icons('4, '), ['vocabulary.svg', 'planned.svg']);
    expect(icons('5, '), isEmpty);
    expect(tester.takeException(), isNull);
  });

  for (final (size, bar, button) in [
    (const Size(800, 390), 48.0, 48.0),
    (const Size(390, 800), 56.0, 54.0),
  ]) {
    testWidgets('chrome height follows a ${size.height} dp high screen', (
      tester,
    ) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        LinguoApp(
          preferences: StudyPreferences(),
          home: Scaffold(
            appBar: AppBar(title: const Text('Title')),
            body: Center(
              child: FilledButton(onPressed: () {}, child: const Text('Go')),
            ),
          ),
        ),
      );
      expect(tester.getSize(find.byType(AppBar)).height, bar);
      expect(
        tester
            .getSize(
              find.descendant(
                of: find.byType(FilledButton),
                matching: find.byType(Material),
              ),
            )
            .height,
        button,
      );
    });
  }

  testWidgets('picker uses library titles, matching counts and semantics', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    onyx(tester);
    await tester.pumpWidget(
      app(
        FlashcardsTab(
          loadWords: () async => [for (var i = 0; i < 25; i++) word(i)],
          loadBooks: () async => [
            const LibraryBook(
              id: 'book0',
              title: 'Corrected title',
              author: '',
              directory: '/tmp',
              fileName: 'book.epub',
              chapterCount: 1,
            ),
          ],
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Typing').first);
    await tester.pumpAndSettle();
    final tile = find.text('Corrected title');
    expect(
      tester.getSemantics(tile),
      isSemantics(
        hasExpandedState: true,
        isExpanded: false,
        hasTapAction: true,
      ),
    );
    await tester.tap(tile);
    await tester.pumpAndSettle();
    expect(
      tester.getSemantics(tile),
      isSemantics(hasExpandedState: true, isExpanded: true, hasTapAction: true),
    );
    expect(find.textContaining('2 sets'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'word24');
    await tester.pumpAndSettle();
    expect(find.textContaining('1 set ·'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'corrected');
    await tester.pumpAndSettle();
    expect(find.textContaining('2 sets'), findsOneWidget);
    semantics.dispose();
  });
}
