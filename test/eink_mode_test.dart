import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:linguo/app/linguo_app.dart';
import 'package:linguo/data/captured_word.dart';
import 'package:linguo/screens/profile_settings_screen.dart';
import 'package:linguo/services/study_account.dart';
import 'package:linguo/services/study_preferences.dart';
import 'package:linguo/theme/app_theme.dart';
import 'package:linguo/theme/eink_theme.dart';
import 'package:linguo/widgets/learning/typing_feedback.dart';
import 'package:linguo/widgets/section_banner.dart';

void main() {
  test('e-ink theme has black controls, white surfaces and strong borders', () {
    final theme = buildAppTheme(eink: true);
    expect(theme.extension<EinkTheme>(), isNotNull);
    expect(theme.scaffoldBackgroundColor, Colors.white);
    expect(theme.colorScheme.primary, Colors.black);
    expect(theme.colorScheme.onSurface, Colors.black);
    expect(theme.colorScheme.error, Colors.black);
    expect(
      theme.inputDecorationTheme.enabledBorder!.borderSide.color,
      Colors.black,
    );
    expect(theme.splashFactory, NoSplash.splashFactory);
    expect(buildAppTheme().extension<EinkTheme>(), isNull);
    expect(buildAppTheme().colorScheme.primary, coral);
  });

  testWidgets(
    'setting switches live, persists and preserves the current route',
    (tester) async {
      final prefs = (await tester.runAsync(
        () async => StudyAccount.inMemory().preferences,
      ))!;
      await tester.pumpWidget(
        LinguoApp(
          preferences: prefs,
          home: _SettingsLauncher(preferences: prefs),
        ),
      );
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'Keep my place');
      await tester.tap(find.text('Open settings'));
      await tester.pumpAndSettle();
      final route = ModalRoute.of(
        tester.element(find.byType(ProfileSettingsScreen)),
      );
      final navigator = tester.state<NavigatorState>(find.byType(Navigator));
      final toggle = find.widgetWithText(SwitchListTile, 'E-ink reader mode');
      Future<void> toggleAndSave(bool value) async {
        await tester.runAsync(() async {
          final saved = Completer<void>();
          void onSaved() {
            if (prefs.einkMode == value && !saved.isCompleted) saved.complete();
          }

          prefs.addListener(onSaved);
          try {
            await tester.tap(toggle);
            await saved.future.timeout(const Duration(seconds: 5));
          } finally {
            prefs.removeListener(onSaved);
          }
        });
        await tester.pumpAndSettle();
      }

      await toggleAndSave(true);
      expect(prefs.einkMode, isTrue);
      expect(tester.widget<SwitchListTile>(toggle).value, isTrue);
      final context = tester.element(find.byType(ProfileSettingsScreen));
      expect(isEink(context), isTrue);
      expect(MediaQuery.disableAnimationsOf(context), isTrue);
      expect(ModalRoute.of(context), same(route));
      expect(
        tester.state<NavigatorState>(find.byType(Navigator)),
        same(navigator),
      );
      await tester.runAsync(() async {
        final restored = StudyPreferences()..restore(prefs.toJson());
        expect(restored.einkMode, isTrue);
        restored.dispose();
      });

      unawaited(
        showDialog<void>(
          context: context,
          builder: (_) => const AlertDialog(content: Text('Monochrome dialog')),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Monochrome dialog'), findsOneWidget);
      navigator.pop();
      await tester.pumpAndSettle();

      await toggleAndSave(false);
      expect(prefs.einkMode, isFalse);
      expect(
        isEink(tester.element(find.byType(ProfileSettingsScreen))),
        isFalse,
      );
      navigator.pop();
      await tester.pumpAndSettle();
      expect(find.text('Keep my place'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
      prefs.dispose();
    },
  );

  testWidgets('wrong answers retain text, icon and strikethrough in e-ink', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(eink: true),
        home: Scaffold(
          body: TypingFeedback(
            correct: false,
            word: CapturedWord(
              word: 'apple',
              sentence: '',
              addedAt: DateTime(2026),
              due: DateTime(2026),
            ),
            attempt: 'pineapple',
            copying: true,
          ),
        ),
      ),
    );
    expect(find.text('Incorrect answer'), findsOneWidget);
    expect(find.text('apple'), findsOneWidget);
    expect(find.byIcon(Icons.close_rounded), findsOneWidget);
    final attempt = tester.widget<Text>(find.text('pineapple'));
    expect(attempt.style!.color, Colors.black);
    expect(attempt.style!.decoration, TextDecoration.lineThrough);
  });
}

class _SettingsLauncher extends StatelessWidget {
  const _SettingsLauncher({required this.preferences});
  final StudyPreferences preferences;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: ListView(
      children: [
        const TextField(),
        TextButton(
          onPressed: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => ProfileSettingsScreen(preferences: preferences),
            ),
          ),
          child: const Text('Open settings'),
        ),
        const SectionBanner(title: 'Books', subtitle: 'Original colour art'),
      ],
    ),
  );
}
