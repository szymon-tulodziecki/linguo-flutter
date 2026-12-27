import 'package:flutter_test/flutter_test.dart';
import 'package:linguo/data/captured_word.dart';
import 'package:linguo/data/review_mode.dart';
import 'package:linguo/data/study_mode.dart';
import 'package:linguo/screens/dashboard_tab.dart';
import 'package:linguo/screens/flashcards_tab.dart';
import 'package:linguo/screens/quiz_screen.dart';
import 'package:linguo/screens/sets_screen.dart';
import 'package:linguo/services/review_scheduler.dart';
import 'package:linguo/services/study.dart';
import 'package:linguo/services/study_account.dart';
import 'package:linguo/services/study_preferences.dart';
import 'package:linguo/utils/day.dart';
import 'package:linguo/widgets/learning/study_mode_button.dart';
import 'package:linguo/widgets/learning/today_card.dart';
import 'package:linguo/widgets/sets/scheduled_card.dart';
import 'package:linguo/widgets/sets/set_catalog_rows.dart';
import 'package:material_ui/material_ui.dart';

import '../integration_test/support.dart';

List<CapturedWord> captured(int count, {String book = 'Moby-Dick'}) => [
  for (var i = 0; i < count; i++)
    CapturedWord(
      word: 'word${'x' * i}',
      translation: 'słowo${'y' * i}',
      sentence: '',
      bookTitle: book,
      addedAt: DateTime(2026, 12, book == 'Moby-Dick' ? 1 : 2, 0, i),
      due: DateTime(2026, 12),
    ),
];

void main() {
  late Study study;

  Future<void> open(
    WidgetTester tester, {
    List<CapturedWord>? words,
    bool eink = false,
    double textScale = 1,
    Size size = const Size(900, 1400),
    Widget? screen,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    study = Study(StudyAccount.inMemory());
    addTearDown(study.close);
    await study.account.edit((store, _) async {
      for (final word in words ?? captured(45)) {
        await store.add(word);
      }
    });
    await tester.pumpWidget(
      themed(
        MediaQuery(
          data: MediaQueryData(
            size: size,
            textScaler: TextScaler.linear(textScale),
          ),
          child: Scaffold(
            body:
                screen ??
                SetsScreen(onOpenLibrary: () {}, loadBooks: () async => []),
          ),
        ),
        eink: eink,
        study: study,
      ),
    );
    await tester.pumpAndSettle();
  }

  Finder inCard(String text) => find.descendant(
    of: find.byType(ScheduledCard),
    matching: find.textContaining(text),
  );
  Finder inRow(String set, Finder matching) => find.descendant(
    of: find.ancestor(of: find.text(set), matching: find.byType(SetTile)),
    matching: matching,
  );

  Future<void> answerQuiz(WidgetTester tester) async {
    final options = find.descendant(
      of: find.byType(QuizScreen),
      matching: find.byType(OutlinedButton),
    );
    await tester.tap(options.first);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Next'));
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
  }

  testWidgets('the card shows the book, knowledge and the next session', (
    tester,
  ) async {
    await open(tester);
    expect(inCard('Practise'), findsOneWidget);
    expect(inCard('Moby-Dick'), findsOneWidget);
    expect(inCard('You know about 0% · 0 of 45 words started'), findsOneWidget);
    expect(inCard('Today: 10 new words'), findsOneWidget);
    expect(inCard('Change book'), findsNothing);
    for (final gone in ['Switch', 'Practising now', 'Mark as learned']) {
      expect(find.text(gone), findsNothing);
    }
  });

  for (final (name, screen) in [
    ('Home', DashboardTab(loadBooks: () async => [])),
    ('Learning', FlashcardsTab(loadBooks: () async => [])),
  ]) {
    for (final (size, eink, scale) in [
      (const Size(320, 640), false, 1.3),
      (const Size(490, 662), true, .85),
      (const Size(985, 616), false, 1.0),
    ]) {
      testWidgets('$name starts the scheduled session at $size', (
        tester,
      ) async {
        await open(
          tester,
          screen: screen,
          size: size,
          eink: eink,
          textScale: scale,
        );
        expect(find.text('Today, 10 words'), findsOneWidget);
        expect(find.text('10 new words'), findsOneWidget);
        await tester.ensureVisible(find.text('Practise'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Practise'));
        await tester.pumpAndSettle();
        expect(find.text('Quick quiz · 1 / 10'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('an answer to the session on $name moves the word', (
      tester,
    ) async {
      await open(tester, screen: screen);
      await tester.tap(find.text('Practise'));
      await tester.pumpAndSettle();
      await answerQuiz(tester);
      expect(study.account.words.where((word) => word.reps > 0), hasLength(1));
    });

    testWidgets('$name shows no session without words', (tester) async {
      await open(tester, screen: screen, words: []);
      expect(find.byType(TodayCard), findsNothing);
    });

    testWidgets('$name offers the next session early', (tester) async {
      await open(tester, screen: screen, words: captured(15));
      for (final word in study.account.words.take(10).toList()) {
        await study.words.saveReview(
          ReviewScheduler.grade(word, true),
          ReviewMode.quiz,
        );
      }
      await tester.pumpAndSettle();
      expect(find.textContaining('Today, '), findsNothing);
      await tester.tap(find.text('Practise early'));
      await tester.pumpAndSettle();
      expect(find.text('Quick quiz · 1 / 5'), findsOneWidget);
    });
  }

  testWidgets('a scheduled answer moves the word', (tester) async {
    await open(tester);
    await tester.tap(find.text('Practise'));
    await tester.pumpAndSettle();
    expect(find.text('Quick quiz · 1 / 10'), findsOneWidget);
    await answerQuiz(tester);
    expect(study.account.words.where((word) => word.reps > 0), hasLength(1));
  });

  testWidgets('a set in the catalog is practised without consequences', (
    tester,
  ) async {
    await open(tester);
    final before = study.account.words.map((word) => word.toJson()).toList();
    await tester.tap(
      inRow(
        'Set 1',
        find.byWidgetPredicate(
          (item) => item is StudyModeButton && item.mode == StudyMode.quiz,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Quick quiz · 1 / 20'), findsOneWidget);
    await answerQuiz(tester);
    expect(study.account.words.map((word) => word.toJson()), before);
    expect(study.account.practised[dayOf(DateTime.now())], hasLength(1));
  });

  testWidgets('practising early leaves out the words answered today', (
    tester,
  ) async {
    await open(tester, words: captured(15));
    for (final word in study.account.words.take(10).toList()) {
      await study.words.saveReview(
        ReviewScheduler.grade(word, true),
        ReviewMode.quiz,
      );
    }
    await tester.pumpAndSettle();
    expect(inCard('10 reviews and 5 new words'), findsOneWidget);
    await tester.tap(find.text('Practise early'));
    await tester.pumpAndSettle();
    expect(find.text('Quick quiz · 1 / 5'), findsOneWidget);
    await answerQuiz(tester);
    expect(study.account.words.where((word) => word.reps > 0), hasLength(11));
  });

  testWidgets('nothing is offered early once every word is done today', (
    tester,
  ) async {
    await open(tester, words: captured(5));
    for (final word in study.account.words.toList()) {
      await study.words.saveReview(
        ReviewScheduler.grade(word, true),
        ReviewMode.quiz,
      );
    }
    await tester.pumpAndSettle();
    expect(inCard('5 reviews'), findsOneWidget);
    expect(find.text('Practise early'), findsNothing);
  });

  testWidgets('a narrow set row offers the modes in one menu', (tester) async {
    await open(tester, size: const Size(360, 740));
    expect(find.byType(StudyModeButton), findsNothing);
    await tester.ensureVisible(find.byTooltip('Practise this set').first);
    await tester.tap(find.byTooltip('Practise this set').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Quiz'));
    await tester.pumpAndSettle();
    expect(find.text('Quick quiz · 1 / 20'), findsOneWidget);
  });

  testWidgets('another book is chosen from the card', (tester) async {
    await open(
      tester,
      words: [
        ...captured(5),
        ...captured(6, book: 'Emma'),
      ],
    );
    await tester.tap(find.text('Change book'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(SimpleDialogOption, 'Emma'));
    await tester.pumpAndSettle();
    expect(study.preferences.path(study.account.words).book!.title, 'Emma');
    expect(inCard('Today: 6 new words'), findsOneWidget);
  });

  testWidgets('Learning offers the session in Quiz, not in Flashcards', (
    tester,
  ) async {
    for (final (mode, count) in [('Quiz', 1), ('Flashcards', 0)]) {
      await open(
        tester,
        screen: FlashcardsTab(
          key: UniqueKey(),
          loadBooks: () async => const [],
        ),
      );
      await tester.tap(find.text(mode).first);
      await tester.pumpAndSettle();
      expect(find.text("Today's session"), findsNWidgets(count));
      expect(tester.takeException(), isNull);
      await tester.pageBack();
      await tester.pumpAndSettle();
    }
  });

  for (final eink in [false, true]) {
    for (final scale in [1.0, 1.6]) {
      testWidgets('card and rows fit a small phone, e-ink $eink, text $scale', (
        tester,
      ) async {
        await open(
          tester,
          words: [
            ...captured(25),
            ...captured(6, book: 'Emma'),
          ],
          eink: eink,
          textScale: scale,
          size: const Size(360, 740),
        );
        expect(find.byType(ScheduledCard), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }
  }
}
