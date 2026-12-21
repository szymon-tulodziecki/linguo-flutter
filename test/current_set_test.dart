import 'package:flutter_test/flutter_test.dart';
import 'package:linguo/data/captured_word.dart';
import 'package:linguo/screens/flashcards_tab.dart';
import 'package:linguo/screens/quiz_screen.dart';
import 'package:linguo/screens/sets_screen.dart';
import 'package:linguo/services/review_scheduler.dart';
import 'package:linguo/services/study.dart';
import 'package:linguo/services/study_account.dart';
import 'package:linguo/services/study_preferences.dart';
import 'package:linguo/widgets/sets/current_set_card.dart';
import 'package:linguo/widgets/sets/set_catalog_rows.dart';
import 'package:material_ui/material_ui.dart';

import '../integration_test/support.dart';

final now = DateTime(2026, 12, 20, 12);

List<CapturedWord> captured(int count) => [
  for (var i = 0; i < count; i++)
    CapturedWord(
      word: 'word${'x' * i}',
      translation: 'słowo${'y' * i}',
      sentence: '',
      bookTitle: 'Moby-Dick',
      addedAt: DateTime(2026, 12, 1, 0, i),
      due: DateTime(2026, 12),
    ),
];

void main() {
  late Study study;

  Future<void> open(
    WidgetTester tester, {
    int words = 45,
    bool eink = false,
  }) async {
    study = Study(StudyAccount.inMemory());
    addTearDown(study.close);
    await study.account.edit((store, _) async {
      for (final word in captured(words)) {
        await store.add(word);
      }
    });
    await tester.pumpWidget(
      themed(
        Scaffold(
          body: SetsScreen(onOpenLibrary: () {}, loadBooks: () async => []),
        ),
        eink: eink,
        study: study,
      ),
    );
    await tester.pumpAndSettle();
  }

  Finder inCard(String text) => find.descendant(
    of: find.byType(CurrentSetCard),
    matching: find.textContaining(text),
  );
  Finder inRow(String set, String text) => find.descendant(
    of: find.ancestor(of: find.text(set), matching: find.byType(SetTile)),
    matching: find.text(text),
  );
  String? current() =>
      study.preferences.path(study.account.words).current?.set.title;
  List<CapturedWord> currentWords() =>
      study.preferences.path(study.account.words).current!.words;

  Future<void> practise(
    WidgetTester tester,
    Iterable<CapturedWord> words, {
    int times = 1,
    int day = 0,
    bool known = true,
  }) async {
    final practised = {for (final word in words) word.identity};
    for (var i = 0; i < times; i++) {
      await study.account.edit((store, _) async {
        for (final word in study.account.words) {
          if (!practised.contains(word.identity)) continue;
          await store.saveReview(
            ReviewScheduler.grade(
              word,
              known,
              at: now.add(Duration(days: day + i + 1 - times)),
            ),
          );
        }
      });
    }
    study.words.revision.value++;
    await tester.pumpAndSettle();
  }

  testWidgets('the current set is shown on top and switched in the catalog', (
    tester,
  ) async {
    await open(tester);
    expect(inCard('LEARNING NOW'), findsOneWidget);
    expect(inCard('Set 1'), findsOneWidget);
    expect(inCard('0 of 20 words practised · next: Set 2'), findsOneWidget);
    expect(inRow('Set 2', 'Switch'), findsOneWidget);

    await tester.ensureVisible(inRow('Set 2', 'Switch'));
    await tester.pumpAndSettle();
    await tester.tap(inRow('Set 2', 'Switch'));
    await tester.pumpAndSettle();
    expect(current(), 'Set 2');
    expect(inCard('next: Set 3'), findsOneWidget);
    expect(inRow('Set 3', 'Switch'), findsOneWidget);
    expect(inRow('Set 3', 'Practising now'), findsNothing);
    final learning = tester.getSize(
      find.ancestor(
        of: inRow('Set 2', 'Practising now'),
        matching: find.byType(FilledButton),
      ),
    );
    final learn = tester.getSize(
      find.ancestor(
        of: inRow('Set 3', 'Switch'),
        matching: find.byType(OutlinedButton),
      ),
    );
    expect(learning, learn);
  });

  testWidgets(
    'the chosen set is marked as practised now, not a second action',
    (tester) async {
      await open(tester);
      final button = tester.widget<FilledButton>(
        find.ancestor(
          of: inRow('Set 1', 'Practising now'),
          matching: find.byType(FilledButton),
        ),
      );
      expect(button.onPressed, isNull);
    },
  );

  for (final (label, target) in [
    ('the card', () => find.text('LEARNING NOW')),
  ]) {
    testWidgets('$label opens practice, not the set editor', (tester) async {
      await open(tester);
      await tester.ensureVisible(target());
      await tester.pumpAndSettle();
      await tester.tap(target());
      await tester.pumpAndSettle();
      final quiz = tester.widget<QuizScreen>(find.byType(QuizScreen));
      expect((quiz.title, quiz.words.length), ('Set 1', 20));
    });
  }

  testWidgets('marking sets as learned goes through the queue', (tester) async {
    await open(tester);
    await practise(tester, study.account.words, times: 3);
    for (final next in ['Set 2', 'Set 3']) {
      await tester.tap(find.text('Mark as learned'));
      await tester.pumpAndSettle();
      expect(current(), next);
      expect(inCard(next), findsOneWidget);
    }
    await tester.tap(find.text('Mark as learned'));
    await tester.pumpAndSettle();
    expect(inCard('No set is ready to learn.'), findsOneWidget);
    expect(find.text('Mark as learned'), findsNothing);

    expect(find.byType(SetTile), findsOneWidget);
    expect(inRow('Learned sets', '3 sets'), findsOneWidget);
    await tester.ensureVisible(find.text('Learned sets'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Learned sets'));
    await tester.pumpAndSettle();
    expect(inRow('Set 1', '20 words · learned'), findsOneWidget);
    await tester.ensureVisible(inRow('Set 1', 'Learn again'));
    await tester.pumpAndSettle();
    await tester.tap(inRow('Set 1', 'Learn again'));
    await tester.pumpAndSettle();
    expect(current(), 'Set 1');
  });

  testWidgets('a set cannot be marked as learned before enough practice', (
    tester,
  ) async {
    await open(tester);
    TextButton button() => tester.widget<TextButton>(
      find.ancestor(
        of: find.text('Mark as learned'),
        matching: find.bySubtype<TextButton>(),
      ),
    );
    final words = currentWords();
    for (final day in [-2, -2, -2, -1]) {
      await practise(tester, words, day: day);
      expect(button().onPressed, isNull);
      expect(inCard('right on 3 different days'), findsOneWidget);
      expect(current(), 'Set 1');
    }
    await practise(tester, words.skip(1));
    expect(button().onPressed, isNull);
    await practise(tester, words.take(1), known: false);
    expect(button().onPressed, isNull);
    await practise(tester, words.take(1));
    expect(button().onPressed, isNull, reason: 'the first answer today missed');
    await practise(tester, words.take(1), day: 1);
    expect(button().onPressed, isNotNull);
    expect(inCard('Every word was right on 3 days.'), findsOneWidget);
    expect(current(), 'Set 1');
    expect(inCard('20 of 20 words practised · next: Set 2'), findsOneWidget);
  });

  testWidgets('undo brings a learned set back as it was', (tester) async {
    await open(tester);
    await practise(tester, currentWords(), times: 3);
    await tester.tap(find.text('Mark as learned'));
    await tester.pumpAndSettle();
    expect(current(), 'Set 2');
    expect(find.text('Set 1 is learned.'), findsOneWidget);
    expect(tester.widget<SnackBar>(find.byType(SnackBar)).persist, isFalse);
    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(current(), 'Set 1');
    expect(find.text('Learned sets'), findsNothing);
  });

  testWidgets('missed words join the current set and its practice', (
    tester,
  ) async {
    await open(tester);
    final words = currentWords();
    await practise(tester, words, times: 3);
    await practise(tester, words.take(2), known: false, day: 1);
    await tester.tap(find.text('Mark as learned'));
    await tester.pumpAndSettle();
    expect(
      find.text('Set 1 is learned. 2 words you missed move on with you.'),
      findsOneWidget,
    );
    expect(inCard('+ 2 to relearn: word, wordx'), findsOneWidget);
    await tester.tap(inCard('Practise').last);
    await tester.pumpAndSettle();
    final quiz = tester.widget<QuizScreen>(find.byType(QuizScreen));
    expect(quiz.title, 'Set 2');
    expect(quiz.words, hasLength(22));
    expect(quiz.words.take(2).map((word) => word.word), ['word', 'wordx']);
  });

  testWidgets('Learning suggests the current set and keeps the others', (
    tester,
  ) async {
    await open(tester);
    await tester.pumpWidget(
      themed(
        FlashcardsTab(loadBooks: () async => []),
        eink: false,
        study: study,
      ),
    );
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Quiz').first);
    await tester.tap(find.text('Quiz').first);
    await tester.pumpAndSettle();
    expect(find.text('SUGGESTED FOR YOU'), findsOneWidget);
    expect(find.text('ALL SETS'), findsOneWidget);
    await tester.tap(find.text('Moby-Dick'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Set 2'));
    await tester.pumpAndSettle();
    QuizScreen quiz() => tester.widget<QuizScreen>(find.byType(QuizScreen));
    expect((quiz().title, quiz().words.length), ('Set 2', 20));
    await practise(tester, quiz().words, times: 3);
    expect(current(), 'Set 1');
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Start Set 1'));
    await tester.pumpAndSettle();
    expect((quiz().title, quiz().words.length), ('Set 1', 20));
  });

  testWidgets('the set editor offers the same choices', (tester) async {
    await open(tester);
    await tester.ensureVisible(find.text('Set 2'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Set 2'));
    await tester.pumpAndSettle();
    Future<void> options() async {
      await tester.tap(find.byTooltip('Set options'));
      await tester.pumpAndSettle();
    }

    MenuItemButton learned() => tester.widget<MenuItemButton>(
      find.widgetWithText(MenuItemButton, 'Mark as learned'),
    );

    await options();
    expect(learned().onPressed, isNull);
    expect(find.textContaining('right on 3 different days'), findsOneWidget);
    await tester.tap(find.widgetWithText(MenuItemButton, 'Switch to this set'));
    await tester.pumpAndSettle();
    expect(current(), 'Set 2');
    await options();
    expect(
      find.widgetWithText(MenuItemButton, 'Switch to this set'),
      findsNothing,
    );
    await tester.tapAt(const Offset(5, 590));
    await tester.pumpAndSettle();

    await practise(tester, currentWords(), times: 3);
    await options();
    expect(find.textContaining('right on 3 different days'), findsNothing);
    await tester.tap(find.text('Mark as learned'));
    await tester.pumpAndSettle();
    expect(current(), 'Set 3');
    await options();
    expect(find.text('Mark as learned'), findsNothing);
    expect(find.text('Learn again'), findsOneWidget);
  });

  testWidgets('another set can be practised without leaving the current one', (
    tester,
  ) async {
    await open(tester);
    await tester.ensureVisible(find.text('Set 2'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Set 2'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Set options'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Practise this set'));
    await tester.pumpAndSettle();
    final quiz = tester.widget<QuizScreen>(find.byType(QuizScreen));
    expect((quiz.title, quiz.words.length), ('Set 2', 20));
    expect(current(), 'Set 1');
  });

  testWidgets('a search hides the card, not the switch', (tester) async {
    await open(tester);
    await tester.enterText(find.byType(TextField), 'set 3');
    await tester.pumpAndSettle();
    expect(find.byType(CurrentSetCard), findsNothing);
    expect(inRow('Set 3', 'Switch'), findsOneWidget);
  });

  for (final eink in [false, true]) {
    for (final scale in [1.0, 2.0]) {
      testWidgets('card and rows fit a small phone, e-ink $eink, text $scale', (
        tester,
      ) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = const Size(320, 640);
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(tester.view.reset);
        addTearDown(tester.platformDispatcher.clearAllTestValues);
        await open(tester, eink: eink);
        expect(tester.takeException(), isNull);
        expect(find.byType(CurrentSetCard), findsOneWidget);
        expect(
          study.preferences.path(study.account.words).sets.map((s) => s.ref),
          hasLength(3),
        );
      });
    }
  }
}
