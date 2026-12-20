import 'package:flutter_test/flutter_test.dart';
import 'package:linguo/services/study_preferences.dart';
import 'package:linguo/theme/app_theme.dart';
import 'package:linguo/widgets/reminder_time_setting.dart';
import 'package:material_ui/material_ui.dart';

Future<StudyPreferences> open(
  WidgetTester tester, {
  SavePreferences? save,
}) async {
  final preferences = StudyPreferences(save: save);
  addTearDown(preferences.dispose);
  await tester.pumpWidget(
    MaterialApp(
      theme: buildAppTheme(),
      home: Scaffold(
        body: ListenableBuilder(
          listenable: preferences,
          builder: (_, _) => ReminderTimeSetting(preferences: preferences),
        ),
      ),
    ),
  );
  return preferences;
}

void main() {
  testWidgets('the reminder time is shown and survives a reload', (
    tester,
  ) async {
    final preferences = await open(tester);
    expect(find.textContaining('18:00'), findsOneWidget);
    await preferences.setReminderTime((hour: 7, minute: 5));
    await tester.pumpAndSettle();
    expect(find.textContaining('07:05'), findsOneWidget);
    final restored = StudyPreferences()..restore(preferences.toJson());
    addTearDown(restored.dispose);
    expect(restored.reminderTime, (hour: 7, minute: 5));
  });

  testWidgets('a failed save keeps the time and says so', (tester) async {
    final preferences = await open(
      tester,
      save: (_) async => throw StateError('offline'),
    );
    await tester.tap(find.text('Reminder time'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(preferences.reminderTime, StudyPreferences.defaultReminderTime);
    expect(find.text('Could not save. Try again.'), findsOneWidget);
  });
}
