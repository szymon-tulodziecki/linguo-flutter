import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:linguo/screens/profile_settings_screen.dart';
import 'package:linguo/services/study_preferences.dart';
import 'package:linguo/theme/app_theme.dart';
import 'package:linguo/widgets/home/dashboard_header.dart';

void main() {
  for (final (width, eink) in [(320.0, false), (900.0, false), (900.0, true)]) {
    testWidgets('settings fit at $width with e-ink $eink', (tester) async {
      tester.view.physicalSize = Size(width, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final dir = Directory.systemTemp.createTempSync('linguo-settings-ui-');
      addTearDown(() => dir.delete(recursive: true));
      final prefs = StudyPreferences(file: File('${dir.path}/prefs.json'));
      addTearDown(prefs.dispose);
      await tester.pumpWidget(
        MaterialApp(
          theme: buildAppTheme(eink: eink),
          home: ProfileSettingsScreen(preferences: prefs),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Make Linguo yours.'), findsOneWidget);
      expect(find.text('Display'), findsOneWidget);
      expect(find.byKey(const Key('settings-cluster')), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Translation languages'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      expect(find.text('Translation languages'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('account menu matches the dashboard and exposes both actions', (
    tester,
  ) async {
    var settings = false;
    var logout = false;
    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(),
        home: Scaffold(
          body: DashboardHeader(
            onSettings: () => settings = true,
            onLogout: () => logout = true,
          ),
        ),
      ),
    );
    await tester.tap(find.byTooltip('Account'));
    await tester.pumpAndSettle();
    expect(find.text('ACCOUNT'), findsOneWidget);
    expect(find.byIcon(Icons.tune_rounded), findsOneWidget);
    expect(find.byIcon(Icons.logout_rounded), findsOneWidget);
    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    expect(settings, isTrue);
    expect(logout, isFalse);
  });

  testWidgets('profile displays and updates persisted study preferences', (
    tester,
  ) async {
    final dir = Directory.systemTemp.createTempSync('linguo-profile-ui-');
    addTearDown(() => dir.delete(recursive: true));
    final prefs = (await tester.runAsync(
      () async => StudyPreferences(file: File('${dir.path}/prefs.json')),
    ))!;
    await tester.runAsync(() => prefs.setDesign('celestial'));
    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(),
        home: ProfileSettingsScreen(preferences: prefs),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Retype corrections'), findsOneWidget);
    final celestial = find.ancestor(
      of: find.text('Celestial'),
      matching: find.byType(InkWell),
    );
    await tester.scrollUntilVisible(
      find.text('Celestial'),
      180,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    expect(
      find.descendant(of: celestial, matching: find.byIcon(Icons.check_circle)),
      findsOneWidget,
    );
    await tester.runAsync(() => prefs.setRetypeMistakes(false));
    await tester.scrollUntilVisible(
      find.text('Retype corrections'),
      -180,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<SwitchListTile>(
            find.widgetWithText(SwitchListTile, 'Retype corrections'),
          )
          .value,
      isFalse,
    );
    await tester.pumpWidget(const SizedBox());
    prefs.dispose();
  });
}
