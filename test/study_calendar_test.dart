import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:linguo/data/captured_word.dart';
import 'package:linguo/data/review_algorithm.dart';
import 'package:linguo/data/study_activity.dart';
import 'package:linguo/services/review_scheduler.dart';
import 'package:linguo/services/study.dart';
import 'package:linguo/services/study_account.dart';
import 'package:linguo/data/word_collection.dart';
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

Finder day(String label) => find.bySemanticsLabel(RegExp('^$label(,|\$)'));

List<int> plannedDays(WidgetTester tester) => [
  for (final element in find.byType(Semantics).evaluate())
    if ((element.widget as Semantics).properties.label case final label?
        when label.contains('planned'))
      int.parse(label.split(',').first),
];

class _Home extends StatefulWidget {
  const _Home(this.study, this.history, this.onPractise);
  final Study study;
  final Future<ActivityHistory> Function(DateTime) history;
  final ValueChanged<List<CapturedWord>> onPractise;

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
          onPractise: widget.onPractise,
          clock: () => today,
        ),
      ),
    ),
  );
}

void main() {
  late Study study;
  late List<CapturedWord> practised;
  setUp(() => today = DateTime(2026, 12, 10, 12));

  Widget home(
    Future<ActivityHistory> Function(DateTime)? history, {
    bool eink = true,
    bool compact = true,
  }) => themed(
    _Home(
      study,
      history ?? (_) async => const ActivityHistory(),
      (words) => practised = words,
    ),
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
    practised = [];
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

  testWidgets('a planned day is as large as the set', (tester) async {
    await open(tester, words: [for (var i = 0; i < 12; i++) 'word${'x' * i}']);
    expect(find.textContaining('12 new words to practise.'), findsOneWidget);

    await study.preferences.setWordsPerSet(5, study.account.words);
    await tester.pumpAndSettle();
    expect(find.textContaining('5 new words to practise.'), findsOneWidget);

    await tester.ensureVisible(find.text('Practise now'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Practise now'));
    expect(practised, hasLength(5));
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
    await tester.tap(day('3'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Practised 12 words.'), findsOneWidget);
    expect(find.textContaining('Read a book.'), findsOneWidget);
    expect(find.text('Practise now'), findsNothing);
    await tester.tap(day('9'));
    await tester.pumpAndSettle();
    expect(find.textContaining('No reading or practice.'), findsOneWidget);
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
    await tester.tap(day('11'));
    await tester.pumpAndSettle();
    expect(find.textContaining('3 reviews to practise.'), findsOneWidget);

    today = DateTime(2026, 12, 11, 12);
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(home(history));
    await tester.pumpAndSettle();
    expect(labels(10), ['10, reading complete, no practice']);
    expect(labels(11), ['11, today, no reading, no practice, 3 words planned']);
    expect(find.textContaining('3 new words to practise.'), findsOneWidget);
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

  testWidgets('a practised set leaves today done until its next review', (
    tester,
  ) async {
    await open(tester, words: [for (var i = 0; i < 8; i++) 'word${'x' * i}']);
    final collection = WordCollection.group(study.account.words).single;
    await study.preferences.setReviewAlgorithm(ReviewAlgorithm.sm2);
    await study.preferences.setWordsPerSet(5, collection.words);
    Future<void> practiseSet(String title) async {
      final item = study.preferences
          .path(study.account.words)
          .sets
          .firstWhere((item) => item.set.title == title);
      await study.account.edit((store, _) async {
        for (final word in item.words) {
          await store.saveReview(ReviewScheduler.grade(word, true, at: today));
        }
      });
      study.words.revision.value++;
      await tester.pumpAndSettle();
    }

    await practiseSet('Set 2');
    expect(find.textContaining('5 new words to practise.'), findsOneWidget);
    await practiseSet('Set 1');
    expect(find.textContaining('Done for today.'), findsOneWidget);
    expect(find.text('Practise now'), findsNothing);
    expect(plannedDays(tester), [11, 17]);

    today = DateTime(2026, 12, 11, 12);
    await practiseSet('Set 1');
    today = DateTime(2026, 12, 12, 12);
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(home(null));
    await tester.pumpAndSettle();
    expect(find.textContaining('Nothing to practise.'), findsOneWidget);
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

  testWidgets('today practises the set being learned and follows a switch', (
    tester,
  ) async {
    await open(tester, words: [for (var i = 0; i < 25; i++) 'word${'x' * i}']);
    final collection = WordCollection.group(study.account.words).single;
    await study.preferences.setWordsPerSet(5, collection.words);
    await tester.pumpAndSettle();
    await study.preferences.learnSet(collection, 'batch-5');
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Practise now'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Practise now'));
    expect(practised.map((word) => word.word.length), [24, 25, 26, 27, 28]);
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
    expect(find.textContaining('1 new word to practise.'), findsOneWidget);
    expect(find.text('Practise now'), findsOneWidget);
    await tester.tap(day('2'));
    await tester.pumpAndSettle();
    expect(find.textContaining('No reading or practice.'), findsNothing);
    expect(find.textContaining('Could not load past days'), findsOneWidget);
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
    expect(find.textContaining('Today ·'), findsOneWidget);
    expect(find.text('Practise now'), findsOneWidget);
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
    expect(find.text('Practise now'), findsOneWidget);
  });

  testWidgets('without past days there is no error and nothing to go back to', (
    tester,
  ) async {
    today = DateTime(2026, 12, 1, 12);
    await open(tester, history: (_) async => throw StateError('offline'));
    expect(find.textContaining('Could not load past days'), findsNothing);
    expect(find.text('Practise now'), findsOneWidget);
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
