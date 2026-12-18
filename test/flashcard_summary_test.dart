import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:linguo/data/captured_word.dart';
import 'package:linguo/data/session_summary.dart';
import 'package:linguo/screens/review_session_screen.dart';
import 'package:linguo/widgets/learning/session_summary_view.dart';
import 'package:linguo/theme/app_theme.dart';
import 'package:linguo/theme/eink_theme.dart';

CapturedWord card(String text) => CapturedWord(
  word: text,
  translation: 't-$text',
  sentence: '',
  addedAt: DateTime(2026),
  due: DateTime(2026),
);

Future<void> grade(WidgetTester tester, String answer) async {
  await tester.tap(find.text('Flip card'));
  await tester.pumpAndSettle();
  await tester.tap(find.text(answer));
  await tester.pumpAndSettle();
}

Widget app(
  List<CapturedWord> words, {
  ThemeData? theme,
  List<CapturedWord>? saved,
  Future<void> Function(CapturedWord)? save,
}) => MaterialApp(
  theme: theme ?? buildAppTheme(),
  home: ReviewSessionScreen(
    loadWords: () async => words,
    saveReview: save ?? (word) async => saved?.add(word),
  ),
);

void main() {
  test('flashcard summary counts known, unknown and unchecked cards', () {
    final cards = [card('one'), card('two'), card('three'), card('four')];
    final summary = SessionSummary.flashcards(cards, {
      2: false,
      0: true,
      1: false,
    });
    expect(summary.headline, '1 / 4 known');
    expect(summary.stats, [
      ('knew it', 1),
      ('didn’t know', 2),
      ('not checked', 1),
    ]);
    expect(summary.missed.map((word) => word.answer), ['t-two', 't-three']);
    expect(summary.practiseAgain, [cards[1], cards[2]]);
    expect(summary.score, .25);
    expect(summary.verdict, '1 card still to check in this set.');
  });

  test('the verdict follows the score once every card is checked', () {
    final cards = [for (var i = 0; i < 10; i++) card('w$i')];
    String verdict(int known) => SessionSummary.flashcards(cards, {
      for (var i = 0; i < 10; i++) i: i < known,
    }).verdict;
    expect(
      SessionSummary.flashcards(cards, {}).verdict,
      'Nothing was checked this time.',
    );
    expect(verdict(9), startsWith('Beautifully done'));
    expect(verdict(6), startsWith('Good progress'));
    expect(verdict(5), startsWith('These words need another pass'));
  });

  testWidgets('the score stays inside its ring with large text', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 740);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(),
        home: MediaQuery(
          data: const MediaQueryData(
            size: Size(360, 740),
            textScaler: TextScaler.linear(2),
          ),
          child: Scaffold(
            body: SessionSummaryView(
              summary: SessionSummary.flashcards([card('one')], {0: true}),
              onPractiseAgain: () {},
            ),
          ),
        ),
      ),
    );
    expect(tester.takeException(), isNull);
    final ring = tester.getRect(find.byType(CircularProgressIndicator));
    final score = tester.getRect(find.text('100%'));
    expect(ring.contains(score.topLeft), isTrue);
    expect(ring.contains(score.bottomRight), isTrue);
  });

  testWidgets('only an unknown card is saved, once, as forgotten', (
    tester,
  ) async {
    final words = [card('one'), card('two'), card('three')];
    final saved = <CapturedWord>[];
    await tester.pumpWidget(app(words, saved: saved));
    await tester.pumpAndSettle();
    await grade(tester, 'Knew it');
    expect(find.text('2 of 3'), findsOneWidget);
    await grade(tester, "Didn't know");
    await tester.tap(find.byTooltip('Previous card'));
    await tester.pumpAndSettle();
    await grade(tester, "Didn't know");
    await grade(tester, 'Knew it');

    expect(find.text('Set complete'), findsOneWidget);
    expect(find.text('2 / 3 known'), findsOneWidget);
    expect(find.text('t-two'), findsOneWidget);
    expect(saved.map((word) => word.word), ['two']);
    expect(saved.single.reps, 1);
    expect(saved.single.lapses, 1);

    await tester.tap(find.text('Practise these again'));
    await tester.pumpAndSettle();
    expect(find.text('1 of 1'), findsOneWidget);
    expect(find.text('two'), findsOneWidget);
    await grade(tester, 'Knew it');
    expect(saved, hasLength(1));
    expect(find.text('1 / 1 known'), findsOneWidget);
    expect(find.text('Practise these again'), findsNothing);
  });

  testWidgets('finish on the last card counts skipped cards as unchecked', (
    tester,
  ) async {
    await tester.pumpWidget(app([card('one'), card('two')]));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Next card'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Finish'));
    await tester.pumpAndSettle();
    expect(find.text('0 / 2 known'), findsOneWidget);
    expect(find.text('not checked'), findsOneWidget);
  });

  testWidgets('self-check and summary fit an Onyx e-ink screen', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(572, 772);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      app([card('one'), card('two')], theme: buildEinkTheme(buildAppTheme())),
    );
    await tester.pumpAndSettle();
    final front = tester.getRect(find.byTooltip('Next card'));
    expect(find.text('Knew it').hitTestable(), findsNothing);
    await tester.tap(find.text('Flip card'));
    await tester.pumpAndSettle();
    expect(tester.getRect(find.byTooltip('Next card')), front);
    expect(find.text('Knew it').hitTestable(), findsOneWidget);
    expect(
      tester.getRect(find.widgetWithText(FilledButton, 'Knew it')).bottom,
      lessThanOrEqualTo(772),
    );
    await tester.tap(find.text("Didn't know"));
    await tester.pumpAndSettle();
    await grade(tester, "Didn't know");
    expect(find.text('0 / 2 known'), findsOneWidget);
    expect(find.text('Practise these again'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a failed save keeps the card so it can be graded again', (
    tester,
  ) async {
    var fail = true;
    final saved = <CapturedWord>[];
    await tester.pumpWidget(
      app(
        [card('one'), card('two')],
        save: (word) async {
          if (fail) throw StateError('offline');
          saved.add(word);
        },
      ),
    );
    await tester.pumpAndSettle();
    await grade(tester, "Didn't know");
    expect(find.text('Could not save. Try again.'), findsOneWidget);
    expect(find.text('1 of 2'), findsOneWidget);
    fail = false;
    await tester.tap(find.text("Didn't know"));
    await tester.pumpAndSettle();
    expect(saved.map((word) => word.word), ['one']);
    expect(find.text('2 of 2'), findsOneWidget);
  });

  testWidgets('cards cannot move while a forgotten card is saving', (
    tester,
  ) async {
    final pending = Completer<void>();
    await tester.pumpWidget(
      app([
        card('one'),
        card('two'),
        card('three'),
      ], save: (_) => pending.future),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Flip card'));
    await tester.pumpAndSettle();
    await tester.tap(find.text("Didn't know"));
    await tester.pump();
    await tester.tap(find.byTooltip('Next card'));
    await tester.drag(find.byType(PageView), const Offset(-300, 0));
    await tester.pumpAndSettle();
    expect(find.text('1 of 3'), findsOneWidget);
    pending.complete();
    await tester.pumpAndSettle();
    expect(find.text('2 of 3'), findsOneWidget);
    await tester.tap(find.byTooltip('Next card'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Finish'));
    await tester.pumpAndSettle();
    expect(find.text('didn’t know'), findsOneWidget);
    expect(find.text('t-one'), findsOneWidget);
  });
}
