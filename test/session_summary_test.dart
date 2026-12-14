import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:linguo/data/captured_word.dart';
import 'package:linguo/data/session_summary.dart';
import 'package:linguo/screens/quiz_screen.dart';
import 'package:linguo/services/typing_session.dart';
import 'package:linguo/theme/app_theme.dart';
import 'package:linguo/widgets/learning/session_summary_view.dart';

CapturedWord word(String spelling, {DateTime? due}) => CapturedWord(
  word: spelling,
  translation: 't-$spelling',
  sentence: '',
  addedAt: DateTime(2026),
  due: due ?? DateTime(2026),
);

Future<void> answer(TypingSession session, String input) async {
  await session.submit(input, unknown: input.isEmpty);
  session.next();
}

void onyx(WidgetTester tester) {
  tester.view.physicalSize = const Size(572, 772);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

void main() {
  test('typing separates first try, corrected and unknown words', () async {
    final saved = <CapturedWord>[];
    final session = TypingSession([
      word('one'),
      word('two'),
      word('three'),
    ], save: (word) async => saved.add(word));
    await answer(session, 'one');
    await answer(session, 'tow');
    await answer(session, '');
    await answer(session, 'two');
    await answer(session, 'three');

    final summary = session.summary;
    expect(session.finished, isTrue);
    expect(summary.headline, '1 / 3 first try');
    expect(summary.stats.map((stat) => stat.$2), [1, 1, 1]);
    expect(summary.missed.map((word) => word.answer), ['two', 'three']);
    expect(summary.missed.first.given, ['tow']);
    expect(summary.missed.last.given, isEmpty);
    expect(summary.practiseAgain, [saved[3], saved[4]]);
  });

  test('typing without mistakes has nothing to practise again', () async {
    final session = TypingSession([word('one')], save: (_) async {});
    await answer(session, 'one');
    expect(session.summary.missed, isEmpty);
    expect(session.summary.practiseAgain, isEmpty);
  });

  test('next reviews are grouped by calendar day', () {
    final summary = SessionSummary.quiz([
      for (final due in [
        DateTime(2026, 12, 9),
        DateTime(2026, 12, 10, 23, 59),
        DateTime(2026, 12, 11, 0, 1),
        DateTime(2026, 12, 14),
        DateTime(2026, 12, 20),
      ])
        AnswerRecord(word: word('w', due: due)),
    ]);
    expect(
      summary.nextReviews(DateTime(2026, 12, 10, 22)),
      '2 words today · 1 word tomorrow · 1 word in 4 days · 1 word later',
    );
  });

  for (final mistake in [false, true]) {
    testWidgets('quiz ends on a summary, mistake: $mistake', (tester) async {
      onyx(tester);
      final saved = <CapturedWord>[];
      await tester.pumpWidget(
        MaterialApp(
          theme: buildAppTheme(eink: true),
          home: QuizScreen(
            title: 'Set 1',
            words: [word('one'), word('two')],
            saveReview: (word) async => saved.add(word),
          ),
        ),
      );
      Future<void> choose({required bool wrong}) async {
        final asked = find.text('t-one').evaluate().isNotEmpty ? 'one' : 'two';
        final other = asked == 'one' ? 'two' : 'one';
        await tester.tap(find.text(wrong ? other : asked));
        await tester.pump();
        await tester.tap(find.text('Next'));
        await tester.pumpAndSettle();
      }

      await choose(wrong: mistake);
      await choose(wrong: false);
      expect(find.byType(QuizScreen), findsOneWidget);
      expect(find.byType(SnackBar), findsNothing);
      expect(
        find.text(mistake ? '1 / 2 correct' : '2 / 2 correct'),
        findsOneWidget,
      );
      final again = find.text('Practise these again');
      if (!mistake) {
        expect(again, findsNothing);
        return;
      }
      await tester.tap(again);
      await tester.pumpAndSettle();
      expect(find.text('Quick quiz · 1 / 1'), findsOneWidget);
      expect(find.byType(OutlinedButton), findsNWidgets(2));
      await choose(wrong: false);
      expect(find.text('1 / 1 correct'), findsOneWidget);
      expect(saved.last.reps, 2);
    });
  }

  for (final scale in [0.85, 1.3]) {
    testWidgets('a long e-ink summary is paged at $scale', (tester) async {
      onyx(tester);
      await tester.pumpWidget(
        MaterialApp(
          theme: buildAppTheme(eink: true),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(scale)),
            child: child!,
          ),
          home: Scaffold(
            appBar: AppBar(title: const Text('Set 1')),
            body: SessionSummaryView(
              fromSets: true,
              onPractiseAgain: () {},
              summary: SessionSummary.typing([
                for (var i = 0; i < 20; i++)
                  AnswerRecord(word: word('word$i'), wrongAnswers: ['typo$i']),
              ]),
            ),
          ),
        ),
      );
      expect(tester.takeException(), isNull);
      expect(find.textContaining('typo0').hitTestable(), findsOneWidget);
      expect(find.byTooltip('Next page').hitTestable(), findsOneWidget);
      for (final label in ['Practise these again', 'Back to sets', 'Done']) {
        expect(find.text(label).hitTestable(), findsOneWidget);
      }
    });
  }

  testWidgets('Back to sets returns one screen and Done returns home', (
    tester,
  ) async {
    final navigator = GlobalKey<NavigatorState>();
    await tester.pumpWidget(
      MaterialApp(navigatorKey: navigator, home: const Text('home')),
    );
    for (final (label, destination) in [
      ('Back to sets', 'picker'),
      ('Done', 'home'),
    ]) {
      navigator.currentState!.popUntil((route) => route.isFirst);
      navigator.currentState!.push(
        MaterialPageRoute<void>(builder: (_) => const Text('picker')),
      );
      navigator.currentState!.push(
        MaterialPageRoute<void>(
          builder: (_) => Scaffold(
            body: SessionSummaryView(
              fromSets: true,
              onPractiseAgain: () {},
              summary: SessionSummary.quiz([AnswerRecord(word: word('one'))]),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text(label));
      await tester.pumpAndSettle();
      expect(find.text(destination), findsOneWidget);
    }
  });

  for (final eink in [false, true]) {
    testWidgets('long missed answers can be read in full, e-ink: $eink', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final answers = [for (var i = 0; i < 12; i++) 'attempt$i'];
      await tester.pumpWidget(
        MaterialApp(
          theme: buildAppTheme(eink: eink),
          home: Scaffold(
            body: SessionSummaryView(
              onPractiseAgain: () {},
              summary: SessionSummary.typing([
                AnswerRecord(word: word('skiff'), wrongAnswers: answers),
              ]),
            ),
          ),
        ),
      );
      await tester.scrollUntilVisible(
        find.text('skiff'),
        100,
        scrollable: find.byType(Scrollable).first,
      );
      if (eink) {
        await tester.tap(find.text('skiff'));
        await tester.pumpAndSettle();
      }
      final given = find.text('Your answer: ${answers.join(', ')}').last;
      expect(tester.widget<Text>(given).maxLines, isNull);
      expect(tester.getSize(given).height, greaterThan(40));
      expect(tester.takeException(), isNull);
    });
  }
}
