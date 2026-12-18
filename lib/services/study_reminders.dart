import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import '../data/study_reminder.dart';
import '../utils/plural.dart';

class StudyReminders {
  StudyReminders._();

  static final instance = StudyReminders._();
  static const delay = Duration(days: 1);
  static const _notificationId = 1;
  static const _details = NotificationDetails(
    android: AndroidNotificationDetails(
      'study_reminders',
      'Study reminders',
      channelDescription: 'Points to the set with the most words due',
    ),
  );

  final opened = ValueNotifier<(String, String)?>(null);
  final _plugin = FlutterLocalNotificationsPlugin();
  Future<bool>? _ready;
  final problem = ValueNotifier<String?>(null);
  int _generation = 0;
  Future<void> _pending = Future.value();

  Future<void> _attempt(Future<void> Function() action) =>
      _pending = _pending.then((_) async {
        try {
          problem.value = null;
          await action();
        } catch (_) {
          problem.value =
              'Could not update study reminders. Reopen the app to try again.';
        }
      });

  static bool get supported => !kIsWeb && Platform.isAndroid;

  Future<bool> start() => _ready ??= _initialize().catchError((Object error) {
    _ready = null;
    problem.value =
        'Could not start study reminders. Reopen the app to try again.';
    return false;
  });

  Future<bool> _initialize() async {
    if (!supported) return false;
    tz_data.initializeTimeZones();
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      ),
      onDidReceiveNotificationResponse: (response) =>
          opened.value = StudyReminder.target(response.payload),
    );
    final launch = await _plugin.getNotificationAppLaunchDetails();
    if (launch != null && launch.didNotificationLaunchApp) {
      opened.value = StudyReminder.target(launch.notificationResponse?.payload);
    }
    return true;
  }

  Future<void> requestPermission() => _attempt(() async {
    if (!await start()) return;
    await _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.requestNotificationsPermission();
  });

  Future<void> schedule(StudyReminder? reminder, DateTime at) async {
    final generation = ++_generation;
    await _attempt(() async {
      if (!await start()) return;
      await _plugin.cancel(id: _notificationId);
      if (reminder == null || generation != _generation) return;
      await _plugin.zonedSchedule(
        id: _notificationId,
        scheduledDate: tz.TZDateTime.from(at, tz.UTC),
        notificationDetails: _details,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        title: 'Time to review: ${reminder.setTitle}',
        body: '${counted(reminder.dueWords, 'word')} due in ${reminder.book}',
        payload: reminder.payload,
      );
      if (generation != _generation) await _plugin.cancel(id: _notificationId);
    });
  }

  Future<void> cancel() async {
    _generation++;
    await _attempt(() async {
      if (await start()) await _plugin.cancel(id: _notificationId);
    });
  }
}
