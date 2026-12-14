import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:linguo/app/app_shell.dart';
import 'package:linguo/screens/study_launcher.dart';
import 'package:linguo/screens/typing_review_screen.dart';
import 'package:linguo/theme/surface_layout.dart';
import 'package:linguo/widgets/home/dashboard_cards.dart';
import 'package:linguo/widgets/home/featured_reading_card.dart';
import 'package:linguo/widgets/language_picker.dart';
import 'package:linguo/widgets/learning/study_mode_tile.dart';

import 'support.dart';

Widget shell({required bool eink}) => themed(
  AppShell(
    loadBooks: () async => [sampleBook],
    loadWords: () async => sampleWords,
  ),
  eink: eink,
);

void expectOnScreen(WidgetTester tester, Finder finder, {double margin = 0}) {
  final screen = visibleArea(tester).deflate(margin);
  final rect = tester.getRect(finder);
  expect(
    screen.contains(rect.topLeft) &&
        screen.contains(rect.bottomRight - const Offset(1, 1)),
    isTrue,
    reason: '$finder at $rect is outside $screen',
  );
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  for (final eink in [true, false]) {
    final mode = eink ? 'eink' : 'colour';

    testWidgets('$mode home shows the current book and keeps menus on screen', (
      tester,
    ) async {
      await tester.pumpWidget(shell(eink: eink));
      await tester.pumpAndSettle();
      await screenshot(tester, '$mode-home');

      final artwork = tester.getRect(
        find.image(
          const AssetImage('assets/illustrations/home-reading-nook.png'),
        ),
      );
      final context = tester.element(find.byType(Scaffold).first);
      if (eink || isTabletSurface(context)) {
        final title = tester.getRect(find.textContaining('A quiet place'));
        expect(artwork.top, lessThan(title.bottom));
        expectOnScreen(tester, find.byType(FeaturedReadingCard).first);
      } else {
        final title = tester.getRect(find.textContaining('A little reading'));
        expect(artwork.top, greaterThanOrEqualTo(title.bottom));
        expectOnScreen(tester, find.byType(ContinueCard).first);
      }

      await tester.tap(find.byTooltip('Account'));
      await tester.pumpAndSettle();
      await screenshot(tester, '$mode-account-menu');
      for (final item in ['Settings', 'Sign out']) {
        expectOnScreen(
          tester,
          find.ancestor(
            of: find.text(item),
            matching: find.byType(MenuItemButton),
          ),
          margin: 8,
        );
      }
    });

    testWidgets('$mode learning tiles in one row share a height', (
      tester,
    ) async {
      await tester.pumpWidget(shell(eink: eink));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Learning').last);
      await tester.pumpAndSettle();
      await screenshot(tester, '$mode-learning');

      Rect tile(StudyMode mode) => tester.getRect(
        find.byWidgetPredicate((w) => w is StudyModeTile && w.mode == mode),
      );
      final typing = tile(StudyMode.typing);
      final flashcards = tile(StudyMode.flashcards);
      if (typing.top == flashcards.top) {
        expect(typing.height, flashcards.height);
      } else {
        expect(flashcards.top, greaterThanOrEqualTo(typing.bottom));
      }
    });

    testWidgets('$mode sets catalogue opens a book', (tester) async {
      await tester.pumpWidget(shell(eink: eink));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Sets').last);
      await tester.pumpAndSettle();
      await screenshot(tester, '$mode-sets');
      await tester.tap(find.text(sampleBook.title).first);
      await tester.pumpAndSettle();
      await screenshot(tester, '$mode-sets-expanded');
      expect(tester.takeException(), isNull);
    });

    testWidgets('$mode language sheet keeps the EPUB hint apart', (
      tester,
    ) async {
      await tester.pumpWidget(
        themed(
          Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: FilledButton(
                  onPressed: () => showLanguagePicker(
                    context,
                    bookId: sampleBook.id,
                    bookLanguage: 'en',
                  ),
                  child: const Text('Open languages'),
                ),
              ),
            ),
          ),
          eink: eink,
        ),
      );
      await tester.tap(find.text('Open languages'));
      await tester.pumpAndSettle();
      await screenshot(tester, '$mode-languages');

      final choice = tester.getRect(find.textContaining('English if unknown'));
      final hint = tester.getRect(find.textContaining('From this EPUB'));
      final save = tester.getRect(find.text('Save'));
      expect(hint.top, greaterThanOrEqualTo(choice.bottom));
      expect(hint.bottom, lessThanOrEqualTo(save.top));
      expect(tester.takeException(), isNull);
    });

    testWidgets('$mode typing keeps the retype field above the real keyboard', (
      tester,
    ) async {
      tester.testTextInput.unregister();
      addTearDown(tester.testTextInput.register);
      await tester.pumpWidget(
        themed(
          TypingReviewScreen(
            title: 'Device test',
            loadDue: () async => [sampleWords.first],
            saveReview: (_) async {},
            requireCorrection: true,
          ),
          eink: eink,
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byType(TextField));
      await waitForKeyboard(tester);
      await screenshot(tester, '$mode-typing-keyboard');

      await tester.tap(find.text("I don't know"));
      await tester.pumpAndSettle();
      await screenshot(tester, '$mode-typing-retype');

      final field = find.byType(TextField);
      expect(tester.widget<TextField>(field).focusNode!.hasFocus, isTrue);
      expectOnScreen(tester, field);
      expectOnScreen(tester, find.text('Confirm correction'));
    });
  }
}
