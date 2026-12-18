import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:linguo/data/review_algorithm.dart';
import 'package:linguo/services/study_preferences.dart';
import 'package:linguo/theme/app_theme.dart';
import 'package:linguo/theme/eink_theme.dart';
import 'package:linguo/widgets/review_algorithm_setting.dart';

Widget app(
  StudyPreferences preferences, {
  ThemeData? theme,
  double scale = 1,
}) => MaterialApp(
  theme: theme ?? buildAppTheme(),
  home: MediaQuery(
    data: MediaQueryData(
      size: const Size(320, 640),
      textScaler: TextScaler.linear(scale),
    ),
    child: Scaffold(
      body: ListenableBuilder(
        listenable: preferences,
        builder: (_, _) => ReviewAlgorithmSetting(preferences: preferences),
      ),
    ),
  ),
);

void main() {
  testWidgets('the switch chooses SM-2 and back, and the choice persists', (
    tester,
  ) async {
    final preferences = StudyPreferences();
    addTearDown(preferences.dispose);
    await tester.pumpWidget(app(preferences));
    expect(find.textContaining('FSRS plans reviews'), findsOneWidget);
    await tester.tap(find.text('Classic scheduling (SM-2)'));
    await tester.pumpAndSettle();
    expect(preferences.reviewAlgorithm, ReviewAlgorithm.sm2);
    expect(find.textContaining('SM-2 plans reviews'), findsOneWidget);
    final restored = StudyPreferences()..restore(preferences.toJson());
    addTearDown(restored.dispose);
    expect(restored.reviewAlgorithm, ReviewAlgorithm.sm2);
    await tester.tap(find.text('Classic scheduling (SM-2)'));
    await tester.pumpAndSettle();
    expect(preferences.reviewAlgorithm, ReviewAlgorithm.fsrs);
  });

  testWidgets('a failed save keeps the choice and says so', (tester) async {
    final preferences = StudyPreferences(
      save: (_) async => throw StateError('offline'),
    );
    addTearDown(preferences.dispose);
    await tester.pumpWidget(app(preferences));
    await tester.tap(find.text('Classic scheduling (SM-2)'));
    await tester.pumpAndSettle();
    expect(preferences.reviewAlgorithm, ReviewAlgorithm.fsrs);
    expect(find.text('Could not save. Try again.'), findsOneWidget);
  });

  for (final (label, theme) in [
    ('standard', buildAppTheme()),
    ('e-ink', buildEinkTheme(buildAppTheme())),
  ]) {
    testWidgets('large text fits a narrow $label screen', (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final preferences = StudyPreferences();
      addTearDown(preferences.dispose);
      await tester.pumpWidget(app(preferences, theme: theme, scale: 2));
      expect(tester.takeException(), isNull);
      expect(find.byType(Switch).hitTestable(), findsOneWidget);
    });
  }
}
