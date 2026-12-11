import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:linguo/app/app_info.dart';
import 'package:linguo/screens/profile_settings_screen.dart';
import 'package:linguo/services/study_account.dart';

void main() {
  test('app version matches the pubspec build name', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    final version = RegExp(
      r'^version:\s*([^+\s]+)',
      multiLine: true,
    ).firstMatch(pubspec)!.group(1);
    expect(appVersion, version);
  });

  testWidgets('settings open the license page listing fsrs', (tester) async {
    LicenseRegistry.addLicense(
      () => Stream.value(
        const LicenseEntryWithLineBreaks([
          'fsrs',
        ], 'MIT License\n\nCopyright (c) 2022 Open Spaced Repetition'),
      ),
    );
    final account = StudyAccount.inMemory();
    await tester.pumpWidget(
      MaterialApp(
        home: ProfileSettingsScreen(preferences: account.preferences),
      ),
    );
    final link = find.text('Open-source licenses');
    await tester.scrollUntilVisible(link, 200);
    await tester.tap(link);
    await tester.pumpAndSettle();

    expect(find.byType(LicensePage), findsOneWidget);
    expect(find.text(appName), findsWidgets);
    expect(find.text(appVersion), findsOneWidget);

    await tester.tap(find.text('fsrs'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Open Spaced Repetition'), findsOneWidget);
  });
}
