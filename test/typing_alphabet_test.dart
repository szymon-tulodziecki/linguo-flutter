import 'package:flutter_test/flutter_test.dart';
import 'package:linguo/app/study_scope.dart';
import 'package:linguo/data/captured_word.dart';
import 'package:linguo/screens/flashcards_tab.dart';
import 'package:linguo/screens/quiz_screen.dart';
import 'package:linguo/data/study_mode.dart';
import 'package:linguo/screens/review_session_screen.dart';
import 'package:linguo/screens/study_launcher.dart';
import 'package:linguo/screens/typing_review_screen.dart';
import 'package:linguo/services/study.dart';
import 'package:linguo/services/study_account.dart';
import 'package:linguo/widgets/learning/study_mode_tile.dart';
import 'package:linguo/widgets/sets/set_catalog_rows.dart';
import 'package:material_ui/material_ui.dart';

import '../integration_test/support.dart';

CapturedWord word(String spelling, String translation, String book) =>
    CapturedWord(
      word: spelling,
      translation: translation,
      sentence: '',
      bookId: book,
      bookTitle: book,
      addedAt: DateTime(2026, 12),
      due: DateTime(2026, 12),
    );

final CapturedWord life = word('жизнь', 'życie', 'Anna Karenina');
final CapturedWord world = word('мир', 'świat', 'War and Peace');

void main() {
  late Study study;

  Future<void> open(
    WidgetTester tester,
    List<CapturedWord> words,
    Widget screen, {
    bool eink = false,
    Size size = const Size(412, 1600),
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    study = Study(StudyAccount.inMemory());
    addTearDown(study.close);
    await study.account.edit((store, _) async {
      for (final word in words) {
        await store.add(word);
      }
    });
    await tester.pumpWidget(
      themed(
        Scaffold(body: screen),
        eink: eink,
        study: study,
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> choose(WidgetTester tester, StudyMode mode) async {
    final tile = find.byWidgetPredicate(
      (widget) => widget is StudyModeTile && widget.mode == mode,
    );
    await tester.ensureVisible(tile);
    await tester.tap(tile);
    await tester.pumpAndSettle();
  }

  for (final eink in [false, true]) {
    testWidgets('Typing refuses a set in another alphabet, e-ink $eink', (
      tester,
    ) async {
      await open(
        tester,
        [life],
        FlashcardsTab(loadBooks: () async => const []),
        eink: eink,
      );
      expect(find.byTooltip('Typing: Needs another keyboard'), findsOneWidget);
      await choose(tester, StudyMode.typing);
      expect(find.text('Needs another keyboard'), findsWidgets);
      for (final tile in tester.widgetList<SetTile>(find.byType(SetTile))) {
        expect(tile.onTap, isNull);
      }
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('Typing leaves out single words in another alphabet', (
    tester,
  ) async {
    final book = [
      word('ship', 'statek', 'Moby-Dick'),
      word('λόγος', 'słowo', 'Moby-Dick'),
    ];
    await open(tester, book, FlashcardsTab(loadBooks: () async => const []));
    await choose(tester, StudyMode.typing);
    await tester.tap(find.text('Start Set 1'));
    await tester.pumpAndSettle();
    expect(find.byType(TypingReviewScreen), findsOneWidget);
    expect(find.text('statek'), findsOneWidget);
    expect(find.text('słowo'), findsNothing);
  });

  for (final eink in [false, true]) {
    for (final size in const [
      Size(360, 640),
      Size(740, 360),
      Size(800, 1280),
    ]) {
      testWidgets('the typing shortcut says why there is nothing to type, '
          '$size, e-ink $eink', (tester) async {
        await open(
          tester,
          [life],
          const TypingReviewScreen(),
          eink: eink,
          size: size,
        );
        expect(find.text('Nothing to type'), findsOneWidget);
        expect(find.byType(TextField), findsNothing);
        expect(tester.takeException(), isNull);
      });
    }
  }

  Future<void> knewIt(WidgetTester tester) async {
    await tester.tap(find.text('Flip card'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Knew it'));
    await tester.pumpAndSettle();
  }

  testWidgets('Knew it counts once for a word no other mode can ask', (
    tester,
  ) async {
    final ship = CapturedWord(
      word: 'schiff',
      translation: 'statek',
      sentence: '',
      sourceLanguage: 'de',
      addedAt: DateTime(2026, 12, 2),
      due: DateTime(2026, 12),
    );
    await open(tester, [life, ship], const ReviewSessionScreen());
    await knewIt(tester);
    await tester.tap(find.byTooltip('Previous card'));
    await tester.pumpAndSettle();
    await knewIt(tester);
    await knewIt(tester);
    final saved = {for (final word in study.account.words) word.word: word};
    expect(saved['жизнь']!.reps, 1);
    expect(saved['жизнь']!.recallDays, hasLength(1));
    expect(saved['schiff']!.reps, 0);
  });

  testWidgets('Knew it changes nothing when a quiz can ask the word', (
    tester,
  ) async {
    await open(tester, [life, world], const ReviewSessionScreen());
    await knewIt(tester);
    await knewIt(tester);
    expect(study.account.words.map((word) => word.reps), [0, 0]);
  });

  testWidgets('one planned word is asked in a quiz and leaves the plan', (
    tester,
  ) async {
    await open(
      tester,
      [life, world],
      Builder(
        builder: (context) => TextButton(
          onPressed: () async =>
              launchPlan(context, await StudyScope.of(context).words.today()),
          child: const Text('Practise'),
        ),
      ),
    );
    expect(await study.words.today(), hasLength(1));
    final planned = (await study.words.today()).single;
    await tester.tap(find.text('Practise'));
    await tester.pumpAndSettle();
    expect(find.byType(QuizScreen), findsOneWidget);
    expect(find.text('жизнь'), findsOneWidget);
    expect(find.text('мир'), findsOneWidget);
    await tester.tap(find.text(planned.word));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(FilledButton).last);
    await tester.pumpAndSettle();
    expect(await study.words.today(), isEmpty);
    expect(
      study.account.words.where((word) => word.reps > 0).single.word,
      planned.word,
    );
  });
}
