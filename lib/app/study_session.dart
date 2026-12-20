import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../screens/library_screen.dart';
import '../services/legacy_study_import.dart';
import '../services/library_service.dart';
import '../services/review_scheduler.dart';
import '../services/study_account.dart';
import '../services/study_live_updates.dart';
import '../data/study_reminder.dart';
import '../services/study_outbox.dart';
import '../services/study_preferences.dart';
import '../services/study_reminders.dart';
import '../services/study.dart';
import 'study_scope.dart';
import '../utils/supabase/client.dart';

class StudySession extends StatefulWidget {
  const StudySession({
    super.key,
    required this.userId,
    required this.child,
    this.openAccount = defaultAccount,
  });
  final String? userId;
  final Widget child;
  final Future<StudyAccount> Function(String? userId) openAccount;

  static Future<StudyAccount> defaultAccount(String? userId) async =>
      userId == null
      ? StudyAccount.inMemory()
      : StudyAccount(supabase, userId, outbox: await openOutbox(userId));

  @override
  State<StudySession> createState() => _StudySessionState();
}

class _StudySessionState extends State<StudySession> {
  LegacyStudyImport? legacy;
  int? skippedWords;
  late Future<void> ready = open();
  late final AppLifecycleListener lifecycle;
  StudyLiveUpdates? live;
  Study? study;
  bool permissionAsked = false;

  void requestReminderPermission() {
    if (permissionAsked || study!.account.words.isEmpty) return;
    permissionAsked = true;
    unawaited(StudyReminders.instance.requestPermission());
  }

  void translateWaiting() => study?.translateWaiting();

  @override
  void initState() {
    super.initState();
    lifecycle = AppLifecycleListener(
      onHide: () {
        translateWaiting();
        unawaited(scheduleReminders());
      },
      onResume: () {
        translateWaiting();
        unawaited(StudyReminders.instance.cancel());
        unawaited(live?.refresh());
      },
    );
  }

  @override
  void dispose() {
    lifecycle.dispose();
    unawaited(live?.stop());
    study?.words.revision.removeListener(requestReminderPermission);
    study?.close();
    StudyReminders.instance.opened.value = false;
    unawaited(StudyReminders.instance.cancel());
    super.dispose();
  }

  Future<void> scheduleReminders() async {
    final current = study;
    if (current == null) return;
    final words = await current.words.load();
    if (!mounted ||
        current != study ||
        WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed) {
      return;
    }
    await StudyReminders.instance.schedule(
      StudyReminder.upcoming(
        current.preferences.path(words),
        now: DateTime.now(),
        time: current.preferences.reminderTime,
        review: ReviewScheduler.expected,
      ),
    );
  }

  Future<void> open() async {
    study?.words.revision.removeListener(requestReminderPermission);
    permissionAsked = false;
    study?.close();
    study = null;
    final previousLive = live;
    live = null;
    await previousLive?.stop();
    final userId = widget.userId;
    final account = await widget.openAccount(userId);
    final current = study = Study(account);
    await account.load();
    live = StudyLiveUpdates(
      account,
      onRefreshed: () {
        current.words.revision.value++;
        LibraryService.revision.value++;
      },
    )..start();
    await LibraryService.adoptDeviceLibrary(account)
        .catchError((_) {}, test: (error) => error is LibraryUnavailable);
    final previous = account.isNew && userId != null
        ? await LegacyStudyImport.find()
        : null;
    if (mounted) legacy = previous;
    current.translateWaiting();
    current.words.revision.addListener(requestReminderPermission);
    requestReminderPermission();
  }

  Future<void> importLegacy(LegacyStudyImport source) async {
    final skipped = await source.importInto(study!.account);
    if (mounted && skipped > 0) setState(() => skippedWords = skipped);
  }

  Widget page(Widget child) => MaterialApp(
    home: Scaffold(body: Center(child: child)),
  );

  @override
  Widget build(BuildContext context) => FutureBuilder<void>(
    future: ready,
    builder: (context, snapshot) {
      final current = study;
      final view = sessionView(context, snapshot);
      return current == null
          ? view
          : StudyScope(
              study: current,
              child: KeyedSubtree(key: ObjectKey(current), child: view),
            );
    },
  );

  Widget sessionView(
    BuildContext context,
    AsyncSnapshot<void> snapshot,
  ) => Builder(
    builder: (context) {
      if (snapshot.hasError) {
        return page(
          Builder(
            builder: (context) => Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('Could not load study data.'),
                FilledButton(
                  onPressed: () => setState(() {
                    ready = open();
                  }),
                  child: const Text('Retry'),
                ),
                TextButton(
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute<void>(
                      builder: (_) => const LibraryScreen(),
                    ),
                  ),
                  child: const Text('Read downloaded books'),
                ),
              ],
            ),
          ),
        );
      }
      if (snapshot.connectionState != ConnectionState.done) {
        return page(const CircularProgressIndicator());
      }
      final source = legacy;
      if (source != null) {
        return page(
          AlertDialog(
            title: const Text('Import study data from this device?'),
            content: const Text(
              'An earlier version saved vocabulary, sets and study settings on '
              'this device. They may belong to someone else who used it. '
              'Import moves them into your account; Discard deletes them.',
            ),
            actions: [
              TextButton(
                onPressed: () => setState(() {
                  ready = source.discard();
                  legacy = null;
                }),
                child: const Text('Discard'),
              ),
              FilledButton(
                onPressed: () => setState(() {
                  ready = importLegacy(source);
                  legacy = null;
                }),
                child: const Text('Import'),
              ),
            ],
          ),
        );
      }
      final skipped = skippedWords;
      if (skipped != null) {
        return page(
          AlertDialog(
            title: const Text('Import finished'),
            content: Text(
              '$skipped saved ${skipped == 1 ? 'entry was' : 'entries were'} '
              'not a single word and stayed out of your vocabulary.',
            ),
            actions: [
              FilledButton(
                onPressed: () => setState(() => skippedWords = null),
                child: const Text('Continue'),
              ),
            ],
          ),
        );
      }
      return widget.child;
    },
  );
}
