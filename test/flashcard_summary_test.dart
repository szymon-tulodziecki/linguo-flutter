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

Widget app(List<CapturedWord> words, {ThemeData? theme}) => MaterialApp(
  theme: theme ?? buildAppTheme(),
  home: ReviewSessionScreen(loadWords: () async => words),
);

void main() {
  test('the summary counts the cards turned over', () {
    final cards = [card('one'), card('two'), card('three')];
    final summary = SessionSummary.flashcards(cards, {cards.first.identity});
    expect(summary.headline, '1 / 3 turned over');
    expect(summary.stats, [('turned over', 1), ('not turned over', 2)]);
    expect(summary.practiseAgain, isEmpty);
    expect(summary.verdict, '2 cards still to turn over in this set.');
    expect(
      SessionSummary.flashcards(cards, {}).verdict,
      'No card was turned over this time.',
    );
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
              summary: SessionSummary.flashcards([card('one')], {'one'}),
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

  testWidgets('a session ends on an Onyx screen without any grade', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(572, 772);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final words = [card('one'), card('two')];
    await tester.pumpWidget(app(words, theme: buildEinkTheme(buildAppTheme())));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Flip card'));
    await tester.pumpAndSettle();
    expect(find.text('Knew it'), findsNothing);
    await tester.tap(find.byTooltip('Next card'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Finish'));
    await tester.pumpAndSettle();
    expect(find.text('1 / 2 turned over'), findsOneWidget);
    expect(words.every((word) => word.reps == 0), isTrue);
    expect(tester.takeException(), isNull);
  });
}
