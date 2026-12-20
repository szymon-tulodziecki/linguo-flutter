import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:linguo/data/captured_word.dart';
import 'package:linguo/data/library_book.dart';
import 'package:linguo/widgets/library/book_cover.dart';
import 'package:linguo/widgets/learning/study_mode_tile.dart';
import 'package:linguo/screens/flashcards_tab.dart';
import 'package:linguo/screens/quiz_screen.dart';
import 'package:linguo/data/study_mode.dart';
import 'package:linguo/screens/typing_review_screen.dart';
import 'package:linguo/theme/app_theme.dart';

final List<CapturedWord> words = List.generate(
  21,
  (i) => CapturedWord(
    word: 'word$i',
    translation: 'słowo$i',
    sentence: 'Hidden context',
    bookId: 'book',
    bookTitle: 'The Old Man and the Sea',
    addedAt: DateTime(2026, 1, 1).add(Duration(seconds: i)),
    due: DateTime(2099),
  ),
);

void main() {
  testWidgets('the empty learning overview links directly to the library', (
    tester,
  ) async {
    var opened = false;
    await tester.pumpWidget(
      MaterialApp(
        home: FlashcardsTab(
          loadWords: () async => [],
          onOpenLibrary: () => opened = true,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Practice overview'), findsNothing);
    final entry = find.widgetWithText(FilledButton, 'Open library');
    await tester.ensureVisible(entry);
    await tester.pumpAndSettle();
    await tester.tap(entry);
    expect(opened, isTrue);
  });

  testWidgets(
    'tablet shows modes and opens the most recently reviewed set first',
    (tester) async {
      tester.view.physicalSize = const Size(1000, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final vocabulary = [...words]
        ..[0] = words[0].copyWith(lastReview: DateTime(2026, 2));
      vocabulary[2] = words[2].copyWith(translation: '');

      const sourceBook = LibraryBook(
        id: 'book',
        title: 'The Old Man and the Sea',
        author: 'Ernest Hemingway',
        directory: '/tmp',
        fileName: 'book.epub',
        chapterCount: 1,
      );
      await tester.pumpWidget(
        MaterialApp(
          home: FlashcardsTab(
            loadWords: () async => vocabulary,
            loadBooks: () async => [sourceBook],
          ),
        ),
      );
      await tester.pumpAndSettle();
      final covers = tester.widgetList<BookCover>(find.byType(BookCover));
      expect(covers.map((cover) => cover.book), [sourceBook, sourceBook]);
      expect(tester.getSize(find.byType(BookCover).first), const Size(64, 96));
      final typing = tester.getTopLeft(find.text('Typing'));
      final cards = tester.getTopLeft(find.text('Flashcards'));
      final quiz = tester.getTopLeft(find.text('Quiz'));
      expect([cards.dy, quiz.dy], everyElement(typing.dy));
      expect(typing.dx, lessThan(cards.dx));
      expect(cards.dx, lessThan(quiz.dx));
      expect(find.text('Recent sets'), findsOneWidget);
      final recent = find.byTooltip('Flashcards');
      expect(
        tester.getTopLeft(recent.first).dx,
        lessThan(tester.getTopLeft(recent.last).dx),
      );
      expect(find.text('Set 1 · 19 words'), findsOneWidget);
      expect(
        tester
            .widget<IconButton>(
              find.byWidgetPredicate(
                (widget) =>
                    widget is IconButton &&
                    widget.tooltip == 'Quiz: Needs two different translations',
              ),
            )
            .onPressed,
        isNull,
      );
      for (final (label, screen) in [
        ('Typing', TypingReviewScreen),
        ('Quiz', QuizScreen),
      ]) {
        await tester.tap(find.byTooltip(label).first);
        await tester.pumpAndSettle();
        expect(find.byType(screen), findsOneWidget);
        await tester.pageBack();
        await tester.pumpAndSettle();
      }
      await tester.tap(recent.first);
      await tester.pumpAndSettle();
      expect(find.text('1 of 19'), findsOneWidget);
    },
  );

  testWidgets('the book catalog keeps batches inside their source book', (
    tester,
  ) async {
    const source = LibraryBook(
      id: 'book',
      title: 'The Old Man and the Sea',
      author: '',
      directory: '/tmp',
      fileName: 'book.epub',
      chapterCount: 1,
    );
    final other = CapturedWord(
      word: 'whale',
      translation: 'wieloryb',
      sentence: '',
      bookId: 'other',
      bookTitle: 'Moby Dick',
      addedAt: DateTime(2026),
      due: DateTime(2026),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: FlashcardsTab(
          loadBooks: () async => [source],
          loadWords: () async => [...words, other],
        ),
      ),
    );
    await tester.tap(find.text('Typing'));
    await tester.pumpAndSettle();
    expect(tester.widget<BookCover>(find.byType(BookCover)).book, source);
    await tester.tap(find.text('Moby Dick'));
    await tester.pumpAndSettle();
    expect(find.text('Set 2'), findsNothing);
    expect(find.textContaining('1 word'), findsOneWidget);
    await tester.tap(find.text('Moby Dick'));
    await tester.pumpAndSettle();
    expect(find.text('Set 1'), findsNothing);
    await tester.enterText(find.byType(TextField), 'sEt 2');
    await tester.pumpAndSettle();
    expect(find.text('Set 2'), findsOneWidget);
    expect(find.text('Moby Dick'), findsNothing);
    await tester.enterText(find.byType(TextField), 'wieloryb');
    await tester.pumpAndSettle();
    expect(find.text('Moby Dick'), findsOneWidget);
    expect(find.text(source.title), findsNothing);
    expect(find.text('Set 1'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'nothing matches');
    await tester.pumpAndSettle();
    expect(find.text('No matching books or sets.'), findsOneWidget);
    await tester.tap(find.byTooltip('Clear search'));
    await tester.pumpAndSettle();
    await tester.tap(find.text(source.title));
    await tester.pumpAndSettle();
    expect(find.textContaining('20 words'), findsNWidgets(2));
    expect(find.text('Set 2'), findsOneWidget);
  });
  testWidgets('a single wide recent set shows three labelled touch targets', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: FlashcardsTab(loadWords: () async => words.take(6).toList()),
      ),
    );
    await tester.pumpAndSettle();
    final tiles = find.byType(StudyModeTile);
    final firstTile = tester.getRect(tiles.first);
    for (final tile in tiles.evaluate().skip(1)) {
      final rect = tester.getRect(find.byWidget(tile.widget));
      expect(rect.top, firstTile.top);
      expect(rect.size, firstTile.size);
    }
    final quiz = find.widgetWithText(OutlinedButton, 'Quiz');
    final card = find.ancestor(of: quiz, matching: find.byType(Material)).first;
    final typing = find.widgetWithText(OutlinedButton, 'Typing');
    expect(tester.getRect(typing).center.dy, tester.getRect(quiz).center.dy);
    expect(tester.getRect(card).right - tester.getRect(quiz).right, 16);
    final firstButton = tester.getSize(
      find.widgetWithText(OutlinedButton, 'Typing'),
    );
    for (final label in ['Typing', 'Flashcards', 'Quiz']) {
      final button = find.widgetWithText(OutlinedButton, label);
      await tester.ensureVisible(button);
      await tester.pumpAndSettle();
      expect(button.hitTestable(), findsOneWidget);
      expect(tester.getSize(button), firstButton);
      expect(tester.getSize(button).height, greaterThanOrEqualTo(48));
    }
  });
  for (final (label, screen) in [
    ('Typing', TypingReviewScreen),
    ('Quiz', QuizScreen),
  ]) {
    testWidgets('$label starts directly from a selected set', (tester) async {
      await tester.pumpWidget(
        MaterialApp(home: FlashcardsTab(loadWords: () async => words)),
      );
      await tester.tap(find.text(label));
      await tester.pumpAndSettle();
      expect(find.text('Search books or sets'), findsOneWidget);
      expect(find.text('Set 1'), findsNothing);
      await tester.tap(find.text('The Old Man and the Sea'));
      await tester.pumpAndSettle();
      if (label == 'Quiz') {
        expect(
          find.textContaining('Needs two different translations'),
          findsOneWidget,
        );
        expect(
          tester
              .widget<ListTile>(find.widgetWithText(ListTile, 'Set 2'))
              .enabled,
          isFalse,
        );
      }
      expect(find.text('Start Set 1'), findsOneWidget);
      await tester.tap(find.text('Set 1'));
      await tester.pumpAndSettle();
      expect(find.byType(screen), findsOneWidget);
    });
  }
  for (final size in [const Size(320, 740), const Size(1000, 800)]) {
    testWidgets('mode selection, sets and flashcards fit at ${size.width}', (
      tester,
    ) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      Widget app(Widget child) => MaterialApp(
        key: UniqueKey(),
        theme: buildAppTheme(),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: const TextScaler.linear(1.3)),
          child: child!,
        ),
        home: child,
      );
      await tester.pumpWidget(app(FlashcardsTab(loadWords: () async => words)));
      await tester.pumpAndSettle();
      expect(find.text('Set 1'), findsNothing);
      await tester.tap(find.text('Flashcards'));
      await tester.pumpAndSettle();
      expect(find.text('Search books or sets'), findsOneWidget);
      await tester.tap(find.text('The Old Man and the Sea'));
      await tester.pumpAndSettle();
      expect(find.text('Set 1'), findsOneWidget);
      expect(find.text('Learn this set'), findsNothing);
      await tester.ensureVisible(find.text('Set 2'));
      await tester.tap(find.text('Set 2'));
      await tester.pumpAndSettle();
      expect(find.text('1 of 1'), findsOneWidget);
      await tester.tap(find.text('Flip card'));
      await tester.pumpAndSettle();
      expect(find.text('słowo20'), findsOneWidget);
      await tester.pumpWidget(
        app(
          TypingReviewScreen(
            loadDue: () async => [words.first],
            saveReview: (_) async {},
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'word0');
      await tester.pump();
      await tester.tap(find.text('Check'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Next'));
      await tester.pumpAndSettle();
      expect(find.text('Set complete'), findsOneWidget);
    });
  }

  for (final scale in [0.85, 1.0, 1.3]) {
    testWidgets('e-ink mode tiles in one row share a height at $scale', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(572, 772);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        MaterialApp(
          theme: buildAppTheme(eink: true),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(scale)),
            child: child!,
          ),
          home: FlashcardsTab(loadWords: () async => words),
        ),
      );
      await tester.pumpAndSettle();
      Rect tile(StudyMode mode) => tester.getRect(
        find.byWidgetPredicate((w) => w is StudyModeTile && w.mode == mode),
      );
      final typing = tile(StudyMode.typing);
      final flashcards = tile(StudyMode.flashcards);
      expect(typing.top, flashcards.top);
      expect(typing.height, flashcards.height);
      expect(tile(StudyMode.quiz).right, lessThanOrEqualTo(572));
    });
  }
}
