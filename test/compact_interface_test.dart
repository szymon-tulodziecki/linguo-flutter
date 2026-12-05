import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:linguo/app/linguo_app.dart';
import 'package:linguo/screens/profile_settings_screen.dart';
import 'package:linguo/screens/study_launcher.dart';
import 'package:linguo/services/study_preferences.dart';
import 'package:linguo/theme/app_theme.dart';
import 'package:linguo/theme/compact_theme.dart';
import 'package:linguo/widgets/learning/study_mode_tile.dart';

void main() {
  for (final width in [320.0, 1072 / 1.875]) {
    testWidgets(
      'learning stays compact at width $width without shrinking book text',
      (tester) async {
        tester.view.physicalSize = Size(width, 772);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final heights = <double>[];
        for (final compact in [false, true]) {
          await tester.pumpWidget(
            MaterialApp(
              theme: buildAppTheme(eink: true, compact: compact),
              home: Scaffold(
                body: ListView(
                  padding: const EdgeInsets.all(20),
                  children: [
                    StudyModeTile(mode: StudyMode.flashcards, onTap: () {}),
                  ],
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          heights.add(tester.getSize(find.byType(StudyModeTile)).height);
          final context = tester.element(find.byType(StudyModeTile));
          expect(bookTextStyle(context).fontSize, 18);
          expect(isCompact(context), compact);
          expect(tester.takeException(), isNull);
        }
        expect(heights.last, lessThanOrEqualTo(heights.first));
        expect(
          buildAppTheme(eink: true, compact: true).navigationBarTheme.height,
          lessThan(buildAppTheme(eink: true).navigationBarTheme.height!),
        );
      },
    );
  }

  testWidgets(
    'compact setting saves and updates appearance on the current screen',
    (tester) async {
      final dir = Directory.systemTemp.createTempSync('linguo-compact-');
      addTearDown(() => dir.delete(recursive: true));
      final file = File('${dir.path}/prefs.json');
      final prefs = (await tester.runAsync(
        () async => StudyPreferences(file: file),
      ))!;
      await tester.pumpWidget(
        LinguoApp(
          preferences: prefs,
          home: ProfileSettingsScreen(preferences: prefs),
        ),
      );
      await tester.pumpAndSettle();
      final toggle = find.widgetWithText(SwitchListTile, 'Compact interface');
      await tester.runAsync(() async {
        final saved = Completer<void>();
        void listener() {
          if (prefs.compactInterface && !saved.isCompleted) saved.complete();
        }

        prefs.addListener(listener);
        try {
          await tester.tap(toggle);
          await saved.future.timeout(const Duration(seconds: 5));
        } finally {
          prefs.removeListener(listener);
        }
        final restored = StudyPreferences(file: file);
        await restored.load();
        expect(restored.compactInterface, isTrue);
        expect(restored.einkMode, isFalse);
        restored.dispose();
      });
      await tester.pumpAndSettle();
      expect(
        isCompact(tester.element(find.byType(ProfileSettingsScreen))),
        isTrue,
      );
      expect(tester.widget<SwitchListTile>(toggle).value, isTrue);
      await tester.pumpWidget(const SizedBox());
      prefs.dispose();
    },
  );
}
