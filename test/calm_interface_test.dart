import 'package:flutter_test/flutter_test.dart';
import 'package:linguo/data/captured_word.dart';
import 'package:linguo/data/review_mode.dart';
import 'package:linguo/data/study_activity.dart';
import 'package:linguo/data/study_mode.dart';
import 'package:linguo/screens/flashcards_tab.dart';
import 'package:linguo/screens/library_screen.dart';
import 'package:linguo/screens/quiz_screen.dart';
import 'package:linguo/screens/review_session_screen.dart';
import 'package:linguo/screens/today_session.dart';
import 'package:linguo/services/review_scheduler.dart';
import 'package:linguo/services/study.dart';
import 'package:linguo/services/study_account.dart';
import 'package:linguo/widgets/home/activity_calendar.dart';
import 'package:linguo/widgets/home/home_dashboard.dart';
import 'package:linguo/widgets/learning/study_mode_button.dart';
import 'package:linguo/widgets/learning/today_card.dart';
import 'package:linguo/widgets/library/library_book_card.dart';
import 'package:linguo/widgets/reader/reader_footer.dart';
import 'package:material_ui/material_ui.dart';

import '../integration_test/support.dart';
import 'eink_paging_test.dart' show books;

List<CapturedWord> _words(int count) => [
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

void _size(WidgetTester tester, Size size) {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

Future<Study> _study(int count) async {
  final study = Study(StudyAccount.inMemory());
  addTearDown(study.close);
  await study.account.edit((store, _) async {
    for (final word in _words(count)) {
      await store.add(word);
    }
  });
  return study;
}

void main() {
  testWidgets('a shorter month fits beside the book while it slides in', (
    tester,
  ) async {
    _size(tester, const Size(985, 616));
    Widget home(DateTime month) => themed(
      Scaffold(
        body: HomeDashboard(
          loading: false,
          book: sampleBook,
          onRead: () {},
          onLibrary: () {},
          onLearn: () {},
          onTyping: () {},
          onSets: () {},
          onRefresh: () async {},
          calendar: ActivityCalendar(
            today: DateTime(2026, 8, 7),
            days: [
              for (var day = 1; day <= 30; day++)
                ActivityDay(
                  date: DateTime(month.year, month.month, day),
                  read: false,
                  practised: 0,
                ),
            ],
          ),
        ),
      ),
      eink: false,
    );
    await tester.pumpWidget(home(DateTime(2026, 8)));
    await tester.pumpAndSettle();
    await tester.pumpWidget(home(DateTime(2026, 9)));
    for (var frame = 0; frame < 5; frame++) {
      await tester.pump(const Duration(milliseconds: 60));
      expect(tester.takeException(), isNull);
    }
    await tester.pumpAndSettle();
  });

  testWidgets('the next session stays visible once today is done', (
    tester,
  ) async {
    final study = await _study(5);
    for (final word in study.account.words.toList()) {
      await study.words.saveReview(
        ReviewScheduler.grade(word, true),
        ReviewMode.quiz,
      );
    }
    await tester.pumpWidget(
      themed(
        FlashcardsTab(loadBooks: () async => []),
        eink: false,
        study: study,
      ),
    );
    await tester.pumpAndSettle();
    expect(
      find.descendant(
        of: find.byType(TodayCard),
        matching: find.textContaining('5 words'),
      ),
      findsOneWidget,
    );
    expect(find.text('Practise early'), findsNothing);
    expect(find.text('Practise'), findsNothing);
  });

  testWidgets('the session card follows the day when the app comes back', (
    tester,
  ) async {
    final study = await _study(5);
    var now = DateTime.now();
    for (final word in study.account.words.toList()) {
      await study.words.saveReview(
        ReviewScheduler.grade(word, true),
        ReviewMode.quiz,
      );
    }
    await tester.pumpWidget(
      themed(
        Scaffold(
          body: TodaySession(
            words: study.account.words,
            stacked: true,
            clock: () => now,
          ),
        ),
        eink: false,
        study: study,
      ),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('Today, '), findsNothing);
    now = now.add(const Duration(days: 30));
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
    expect(find.text('Today, 5 words'), findsOneWidget);
    expect(find.text('Practise'), findsOneWidget);
  });

  testWidgets('a disabled mode of a recent set opens nothing', (tester) async {
    _size(tester, const Size(390, 1200));
    final study = await _study(1);
    await tester.pumpWidget(
      themed(
        FlashcardsTab(loadBooks: () async => []),
        eink: false,
        study: study,
      ),
    );
    await tester.pumpAndSettle();
    final quiz = find.byWidgetPredicate(
      (widget) => widget is StudyModeButton && widget.mode == StudyMode.quiz,
    );
    expect(tester.widget<StudyModeButton>(quiz).unavailable, isNotNull);
    await tester.tap(quiz);
    await tester.pumpAndSettle();
    expect(find.byType(ReviewSessionScreen), findsNothing);
    expect(find.byType(QuizScreen), findsNothing);
  });

  testWidgets('a long library builds only the rows near the screen', (
    tester,
  ) async {
    _size(tester, const Size(390, 844));
    await tester.pumpWidget(
      themed(LibraryScreen(loadBooks: () async => books(200)), eink: false),
    );
    await tester.pumpAndSettle();
    final built = find.byType(LibraryBookCard, skipOffstage: false);
    expect(built, findsWidgets);
    expect(built.evaluate().length, lessThan(30));
  });

  for (final scale in [1.0, 1.4, 2.0]) {
    testWidgets('the reader footer keeps its height at $scale', (tester) async {
      _size(tester, const Size(360, 700));
      final heights = <double>{};
      for (final (page, pages, chapter) in [(1, 9, 1), (899, 900, 29)]) {
        await tester.pumpWidget(
          themed(
            MediaQuery(
              data: MediaQueryData(textScaler: TextScaler.linear(scale)),
              child: Scaffold(
                bottomNavigationBar: ReaderFooter(
                  page: page,
                  pages: pages,
                  chapter: chapter,
                  chapters: 30,
                  onTurn: (_) {},
                ),
              ),
            ),
            eink: false,
          ),
        );
        heights.add(tester.getSize(find.byType(ReaderFooter)).height);
      }
      expect(heights, hasLength(1));
      expect(tester.takeException(), isNull);
    });
  }
}
