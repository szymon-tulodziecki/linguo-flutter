import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:linguo/data/captured_word.dart';
import 'package:linguo/data/review_algorithm.dart';
import 'package:linguo/data/study_activity.dart';
import 'package:linguo/data/study_rhythm.dart';
import 'package:linguo/services/review_scheduler.dart';
import 'package:linguo/services/study.dart';
import 'package:linguo/services/study_account.dart';
import 'package:linguo/services/study_preferences.dart';
import 'package:linguo/widgets/home/month_swipe.dart';
import 'package:linguo/widgets/home/study_calendar.dart';
import 'package:material_ui/material_ui.dart';

import '../integration_test/support.dart';

DateTime today = DateTime(2026, 12, 10, 12);

CapturedWord word(String spelling, {int order = 0}) => CapturedWord(
  word: spelling,
  translation: 'x$spelling',
  sentence: '',
  addedAt: DateTime(2026, 12).add(Duration(minutes: order)),
  due: DateTime(2026, 12),
);

String labelOf(int day) => [
  for (final element in find.byType(Semantics).evaluate())
    if ((element.widget as Semantics).properties.label case final label?
        when label.startsWith('$day,'))
      label,
].single;

Finder day(String label) => find.bySemanticsLabel(RegExp('^$label(,|\$)'));

List<int> plannedDays(WidgetTester tester) => [
  for (final element in find.byType(Semantics).evaluate())
    if ((element.widget as Semantics).properties.label case final label?
        when label.contains('planned'))
      int.parse(label.split(',').first),
];

class _Home extends StatefulWidget {
  const _Home(this.study, this.history);
  final Study study;
  final Future<ActivityHistory> Function(DateTime) history;

  @override
  State<_Home> createState() => _HomeState();
}

class _HomeState extends State<_Home> {
  @override
  Widget build(BuildContext context) => Scaffold(
    body: SingleChildScrollView(
      child: ListenableBuilder(
        listenable: widget.study.words.revision,
        builder: (context, _) => StudyCalendar(
          books: const [],
          words: widget.study.account.words,
          loadHistory: widget.history,
          clock: () => today,
        ),
      ),
    ),
  );
}

void main() {
  late Study study;
  setUp(() => today = DateTime(2026, 12, 10, 12));

  Widget home(
    Future<ActivityHistory> Function(DateTime)? history, {
    bool eink = true,
    bool compact = true,
  }) => themed(
    _Home(study, history ?? (_) async => const ActivityHistory()),
    eink: eink,
    compact: compact,
    study: study,
  );

  Future<void> open(
    WidgetTester tester, {
    List<String> words = const ['whale'],
    Future<ActivityHistory> Function(DateTime)? history,
    bool eink = true,
    bool compact = true,
  }) async {
    study = Study(StudyAccount.inMemory());
    addTearDown(study.close);
    await study.preferences.setRhythm(
      const StudyRhythm(every: 1, newWords: 20),
    );
    await study.account.edit((store, _) async {
      for (final (index, spelling) in words.indexed) {
        await store.add(word(spelling, order: index));
      }
    });
    await tester.pumpWidget(home(history, eink: eink, compact: compact));
    await tester.pumpAndSettle();
  }

  testWidgets('switching the algorithm moves the planned days at once', (
    tester,
  ) async {
    await open(tester);
    final fsrs = plannedDays(tester);
    expect(fsrs.take(2), [10, 11]);

    await study.preferences.setReviewAlgorithm(ReviewAlgorithm.sm2);
    await tester.pumpAndSettle();
    expect(plannedDays(tester), [10, 11, 17]);

    await study.preferences.setReviewAlgorithm(ReviewAlgorithm.fsrs);
    await tester.pumpAndSettle();
    expect(plannedDays(tester), fsrs);
  });

  testWidgets('the rhythm sets the new words and the days between sessions', (
    tester,
  ) async {
    await open(tester, words: [for (var i = 0; i < 12; i++) 'word${'x' * i}']);
    expect(labelOf(10), endsWith('12 words planned'));

    await study.preferences.setRhythm(const StudyRhythm(every: 3, newWords: 5));
    await tester.pumpAndSettle();
    expect(plannedDays(tester).take(3), [10, 13, 16]);
    expect(labelOf(10), endsWith('5 words planned'));
  });

  testWidgets('the whole month shows reading, practice and planned days', (
    tester,
  ) async {
    await open(
      tester,
      history: (_) async => ActivityHistory(
        practised: {DateTime(2026, 12, 3): 12},
        read: {for (var d = 1; d <= 8; d++) DateTime(2026, 12, d)},
      ),
    );
    expect(find.text('December 2026'), findsOneWidget);
    expect(find.text('PRACTICE 1 DAY'), findsOneWidget);
    expect(find.text('READ 8 DAYS'), findsOneWidget);
    for (var d = 1; d <= 31; d++) {
      expect(day('$d'), findsOneWidget);
    }
    expect(labelOf(3), '3, reading complete, practice complete');
    expect(labelOf(9), '9, no reading, no practice');
    expect(find.textContaining('to practise'), findsNothing);
    expect(find.text('Practise now'), findsNothing);
  });

  testWidgets('a planned day spent reading moves its words to the next day', (
    tester,
  ) async {
    var read = <DateTime>{};
    today = DateTime(2026, 12, 10, 12);
    Future<ActivityHistory> history(DateTime _) async =>
        ActivityHistory(read: read);
    List<String> labels(int day) => [
      for (final element in find.byType(Semantics).evaluate())
        if ((element.widget as Semantics).properties.label case final label?
            when label.startsWith('$day,') || label == '$day')
          label,
    ];

    read = {DateTime(2026, 12, 10)};
    await open(tester, words: ['sea', 'whale', 'ship'], history: history);
    expect(labels(10), [
      '10, today, reading complete, no practice, 3 words planned',
    ]);
    expect(labels(11).single, endsWith('3 words planned'));

    today = DateTime(2026, 12, 11, 12);
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(home(history));
    await tester.pumpAndSettle();
    expect(labels(10), ['10, reading complete, no practice']);
    expect(labels(11), ['11, today, no reading, no practice, 3 words planned']);
    expect(
      study.account.words.map((word) => word.due),
      everyElement(DateTime(2026, 12)),
    );
  });

  testWidgets('other months load their own days', (tester) async {
    final asked = <DateTime>[];
    await open(
      tester,
      history: (month) async {
        asked.add(month);
        return ActivityHistory(
          read: {if (month.month == 11) DateTime(2026, 11, 30)},
          since: DateTime(2026, 11, 30),
        );
      },
    );
    await tester.tap(find.byTooltip('Previous month'));
    await tester.pumpAndSettle();
    expect(find.text('November 2026'), findsOneWidget);
    expect(find.text('PRACTICE 0 DAYS'), findsOneWidget);
    expect(find.text('READ 1 DAY'), findsOneWidget);
    expect(
      tester
          .widget<IconButton>(
            find.widgetWithIcon(IconButton, Icons.chevron_left),
          )
          .onPressed,
      isNull,
    );
    for (var step = 0; step < 4; step++) {
      await tester.tap(find.byTooltip('Next month'));
      await tester.pumpAndSettle();
    }
    expect(find.text('March 2027'), findsOneWidget);
    final next = tester.widget<IconButton>(
      find.widgetWithIcon(IconButton, Icons.chevron_right),
    );
    expect(next.onPressed, isNull);
    expect(asked, [DateTime(2026, 12), DateTime(2026, 11)]);
  });

  testWidgets('a finished session leaves today done until the next one', (
    tester,
  ) async {
    await open(tester, words: [for (var i = 0; i < 5; i++) 'word${'x' * i}']);
    await study.preferences.setReviewAlgorithm(ReviewAlgorithm.sm2);
    Future<void> practise(int count) async {
      final words = study.preferences.path(study.account.words);
      final session = [...words.started, ...words.fresh].take(count).toList();
      await study.account.edit((store, _) async {
        for (final word in session) {
          await store.saveReview(ReviewScheduler.grade(word, true, at: today));
        }
      });
      study.words.revision.value++;
      await tester.pumpAndSettle();
    }

    await practise(3);
    expect(plannedDays(tester), contains(10));
    await practise(5);
    expect(labelOf(10), '10, today, no reading, practice complete');
    expect(plannedDays(tester), [11, 17]);

    today = DateTime(2026, 12, 11, 12);
    await practise(5);
    today = DateTime(2026, 12, 12, 12);
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(home(null));
    await tester.pumpAndSettle();
    expect(labelOf(12), '12, today, no reading, no practice');
    expect(plannedDays(tester), [17]);
  });

  testWidgets('a swipe turns the month and stops three months ahead', (
    tester,
  ) async {
    await open(
      tester,
      history: (_) async => ActivityHistory(since: DateTime(2026, 10, 7)),
    );
    final grid = find.byType(MonthSwipe);
    Future<void> swipe(double dx) async {
      await tester.drag(grid, Offset(dx, 0));
      await tester.pumpAndSettle();
    }

    await swipe(-200);
    expect(find.text('January 2027'), findsOneWidget);
    await swipe(200);
    await swipe(200);
    expect(find.text('November 2026'), findsOneWidget);
    await swipe(30);
    expect(find.text('November 2026'), findsOneWidget);
    final flick = await tester.startGesture(tester.getCenter(grid));
    for (var step = 1; step <= 5; step++) {
      await flick.moveBy(
        const Offset(-9, 0),
        timeStamp: Duration(milliseconds: 10 * step),
      );
    }
    await flick.up(timeStamp: const Duration(milliseconds: 50));
    await tester.pumpAndSettle();
    expect(find.text('December 2026'), findsOneWidget);
    for (var step = 0; step < 5; step++) {
      await swipe(-200);
    }
    expect(find.text('March 2027'), findsOneWidget);
    await tester.drag(grid, const Offset(0, -60));
    await tester.pumpAndSettle();
    expect(find.text('March 2027'), findsOneWidget);
  });

  testWidgets('an e-ink swipe shows the next month without animation', (
    tester,
  ) async {
    await open(tester, eink: true);
    await tester.drag(find.byType(MonthSwipe), const Offset(-200, 0));
    await tester.pump();
    expect(find.text('January 2027'), findsOneWidget);
    expect(tester.hasRunningAnimations, isFalse);
  });

  testWidgets('a failed month says so and can be loaded again', (tester) async {
    var offline = true;
    await open(
      tester,
      history: (_) async => offline
          ? throw StateError('offline')
          : ActivityHistory(practised: {DateTime(2026, 12, 2): 3}),
    );
    expect(find.textContaining('Could not load past days'), findsOneWidget);
    expect(plannedDays(tester), contains(10));
    offline = false;
    await tester.tap(find.textContaining('Try again'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Could not load past days'), findsNothing);
    expect(find.text('PRACTICE 1 DAY'), findsOneWidget);
    expect(find.text('READ 0 DAYS'), findsOneWidget);
  });

  testWidgets('the first day of a month has no past days to miss', (
    tester,
  ) async {
    today = DateTime(2026, 12, 15, 12);
    await open(tester, history: (_) async => throw StateError('offline'));
    expect(find.textContaining('Could not load past days'), findsOneWidget);
    today = DateTime(2027, 1, 1, 12);
    study.words.revision.value++;
    await tester.pumpAndSettle();
    expect(find.text('January 2027'), findsOneWidget);
    expect(plannedDays(tester), contains(1));
    expect(find.textContaining('Could not load past days'), findsNothing);
  });

  testWidgets('a day practised here stays marked after the next practice', (
    tester,
  ) async {
    final asked = <DateTime>[];
    await open(
      tester,
      history: (month) async {
        asked.add(today);
        return const ActivityHistory();
      },
    );
    Future<void> practise() async {
      await study.account.edit(
        (store, _) => store.saveReview(
          ReviewScheduler.grade(study.account.words.single, true, at: today),
        ),
      );
      study.words.revision.value++;
      await tester.pumpAndSettle();
    }

    await practise();
    expect(find.text('PRACTICE 1 DAY'), findsOneWidget);
    expect(find.text('READ 0 DAYS'), findsOneWidget);
    today = DateTime(2026, 12, 11, 12);
    await practise();
    expect(find.text('PRACTICE 2 DAYS'), findsOneWidget);
    expect(find.text('READ 0 DAYS'), findsOneWidget);
    expect(asked, [DateTime(2026, 12, 10, 12), today]);
  });

  testWidgets('a new day is noticed when the app comes back', (tester) async {
    today = DateTime(2026, 12, 31, 22);
    await open(tester);
    today = DateTime(2027, 1, 1, 8);
    for (final state in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    await tester.pumpAndSettle();
    expect(find.text('January 2027'), findsOneWidget);
    expect(plannedDays(tester), contains(1));
  });

  testWidgets('without past days there is no error and nothing to go back to', (
    tester,
  ) async {
    today = DateTime(2026, 12, 1, 12);
    await open(tester, history: (_) async => throw StateError('offline'));
    expect(find.textContaining('Could not load past days'), findsNothing);
    expect(plannedDays(tester), contains(1));
    await tester.drag(find.byType(MonthSwipe), const Offset(200, 0));
    await tester.pumpAndSettle();
    expect(find.text('December 2026'), findsOneWidget);
    final previous = tester.widget<IconButton>(
      find.widgetWithIcon(IconButton, Icons.chevron_left),
    );
    expect(previous.onPressed, isNull);
  });

  for (final (eink, compact) in [(false, false), (true, false), (true, true)]) {
    for (final scale in [1.0, 2.0]) {
      testWidgets('the month fits a small phone, e-ink $eink, '
          'compact $compact, text $scale', (tester) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = const Size(320, 568);
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(tester.view.reset);
        addTearDown(tester.platformDispatcher.clearAllTestValues);
        await open(tester, eink: eink, compact: compact);
        expect(tester.takeException(), isNull);
        final folder = eink ? 'eink' : 'color';
        final icons = tester
            .widgetList<SvgPicture>(find.byType(SvgPicture))
            .map((icon) => (icon.bytesLoader as SvgAssetLoader).assetName);
        expect(icons, contains('assets/icons/activity/$folder/planned.svg'));
      });
    }
  }
}
