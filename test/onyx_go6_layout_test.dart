import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:linguo/app/app_shell.dart';
import 'package:linguo/data/captured_word.dart';
import 'package:linguo/data/study_activity.dart';
import 'package:linguo/data/study_plan.dart';
import 'package:linguo/theme/app_theme.dart';
import 'package:linguo/widgets/home/activity_calendar.dart';
import 'package:linguo/widgets/home/home_dashboard.dart';
import 'package:linguo/widgets/learning/today_card.dart';
import 'package:linguo/widgets/sets/collection_welcome.dart';

import 'eink_paging_test.dart' show books, words;

const _screens = {
  'Onyx Go 6 at 350 dpi': Size(1072 / (350 / 160), 1448 / (350 / 160)),
  'Onyx Go 6 at 300 dpi': Size(1072 / (300 / 160), 1448 / (300 / 160)),
};

CapturedWord _word(int i) => CapturedWord(
  word: 'word$i',
  sentence: '',
  translation: 'słowo$i',
  addedAt: DateTime(2026),
  due: DateTime(2026),
);

final _today = DateTime(2026, 8, 7);
final _planned = PlannedDay(_today, [_word(1), _word(2)]);

ActivityCalendar _sixWeeks() => ActivityCalendar(
  today: _today,
  days: [
    for (var day = 1; day <= 31; day++)
      ActivityDay(
        date: DateTime(2026, 8, day),
        read: day.isOdd,
        practised: day < 7 ? 3 : 0,
        planned: day >= 7 ? _planned : null,
      ),
  ],
);

void main() {
  setUpAll(() async {
    for (final family in ['Nunito', 'Literata']) {
      await (FontLoader(
        family,
      )..addFont(rootBundle.load('assets/fonts/$family-Regular.ttf'))).load();
    }
  });

  Future<void> show(
    WidgetTester tester,
    Size screen,
    double scale,
    Widget home,
  ) async {
    tester.view.physicalSize = screen;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(eink: true, compact: true),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: TextScaler.linear(scale),
            padding: const EdgeInsets.only(top: 37),
          ),
          child: child!,
        ),
        home: home,
      ),
    );
    await tester.pumpAndSettle();
  }

  ScrollPosition homeScroll(WidgetTester tester) => tester
      .state<ScrollableState>(
        find
            .descendant(
              of: find.byType(HomeDashboard),
              matching: find.byType(Scrollable),
            )
            .first,
      )
      .position;

  for (final MapEntry(key: name, value: screen) in _screens.entries) {
    for (final scale in [.85, 1.0]) {
      testWidgets('the e-ink Home fits one $name screen at $scale', (
        tester,
      ) async {
        await show(
          tester,
          screen,
          scale,
          AppShell(
            loadBooks: () async => books(3),
            loadWords: () async => words(3),
          ),
        );
        expect(homeScroll(tester).maxScrollExtent, 0);
        expect(find.byType(QuickActions).hitTestable(), findsOneWidget);
        final page = tester.getRect(
          find
              .descendant(
                of: find.byType(HomeDashboard),
                matching: find.byType(Scrollable),
              )
              .first,
        );

        await tester.pumpWidget(
          MaterialApp(
            theme: buildAppTheme(eink: true, compact: true),
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(textScaler: TextScaler.linear(scale)),
              child: child!,
            ),
            home: Scaffold(
              body: Align(
                alignment: Alignment.topLeft,
                child: SizedBox.fromSize(
                  size: page.size,
                  child: HomeDashboard(
                    loading: false,
                    book: books(1).first,
                    onRead: () {},
                    onLibrary: () {},
                    onLearn: () {},
                    onTyping: () {},
                    onSets: () {},
                    onRefresh: () async {},
                    calendar: _sixWeeks(),
                    today: (padding, {required stacked}) => Padding(
                      padding: padding,
                      child: TodayCard(
                        session: _planned,
                        today: _today,
                        stacked: stacked,
                        onPractise: () {},
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(homeScroll(tester).maxScrollExtent, 0);
        expect(tester.takeException(), isNull);
      });
    }
  }

  for (final scale in [.85, 1.3]) {
    testWidgets('the e-ink Home scrolls to its quick actions on a landscape '
        'Onyx Go 6 at $scale', (tester) async {
      final portrait = _screens.values.first;
      await show(
        tester,
        Size(portrait.height, portrait.width),
        scale,
        AppShell(
          loadBooks: () async => books(3),
          loadWords: () async => words(3),
        ),
      );
      expect(tester.takeException(), isNull);
      final actions = find.byType(QuickActions);
      await tester.scrollUntilVisible(
        actions,
        200,
        scrollable: find
            .descendant(
              of: find.byType(HomeDashboard),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await tester.pumpAndSettle();
      expect(actions.hitTestable(), findsOneWidget);
    });
  }

  for (final scale in [.85, 1.0]) {
    testWidgets(
      'the first-word card takes a quarter of the Onyx Go 6 at $scale',
      (tester) async {
        final screen = _screens.values.first;
        await show(
          tester,
          screen,
          scale,
          Scaffold(
            body: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: CollectionWelcome(
                title: 'Your first practice set starts with a book.',
                message: 'Save a word while reading to build your first practice set.',
                onOpenLibrary: () {},
              ),
            ),
          ),
        );
        expect(
          tester.getSize(find.byType(CollectionWelcome)).height,
          lessThanOrEqualTo(screen.height / 4),
        );
      },
    );
  }
}
