import 'package:flutter_test/flutter_test.dart';
import 'package:linguo/services/study.dart';
import 'package:linguo/services/study_account.dart';
import 'package:linguo/theme/app_theme.dart';
import 'package:linguo/theme/eink_theme.dart';
import 'package:linguo/widgets/study_rhythm_settings.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  for (final eink in [false, true]) {
    testWidgets('the rhythm is chosen on a small phone, e-ink $eink', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(360, 740);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final study = Study(StudyAccount.inMemory());
      addTearDown(study.close);
      await tester.pumpWidget(
        MaterialApp(
          theme: eink ? buildEinkTheme(buildAppTheme()) : buildAppTheme(),
          home: Scaffold(
            body: ListenableBuilder(
              listenable: study.preferences,
              builder: (_, _) =>
                  StudyRhythmSettings(preferences: study.preferences),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Practice sessions'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Every 3 days'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('New words per session'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('20 words'));
      await tester.pumpAndSettle();
      expect(study.preferences.rhythm.every, 3);
      expect(study.preferences.rhythm.newWords, 20);
      expect(find.text('Every 3 days'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
