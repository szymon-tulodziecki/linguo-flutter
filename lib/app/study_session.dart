import 'dart:async';

import 'package:flutter/material.dart';

import '../screens/library_screen.dart';
import '../services/legacy_study_import.dart';
import '../services/library_service.dart';
import '../services/study_account.dart';
import '../services/study_live_updates.dart';
import '../services/study_outbox.dart';
import '../services/translation_queue.dart';
import '../services/word_service.dart';
import '../utils/supabase/client.dart';

class StudySession extends StatefulWidget {
  const StudySession({super.key, required this.userId, required this.child});
  final String? userId;
  final Widget child;

  @override
  State<StudySession> createState() => _StudySessionState();
}

class _StudySessionState extends State<StudySession> {
  LegacyStudyImport? legacy;
  int? skippedWords;
  late Future<void> ready = open();
  late final AppLifecycleListener lifecycle;
  StudyLiveUpdates? live;

  @override
  void initState() {
    super.initState();
    lifecycle = AppLifecycleListener(
      onHide: translateWaitingWords,
      onResume: () {
        translateWaitingWords();
        unawaited(live?.refresh());
      },
    );
  }

  @override
  void dispose() {
    lifecycle.dispose();
    unawaited(live?.stop());
    super.dispose();
  }

  Future<void> open() async {
    final userId = widget.userId;
    final account = userId == null
        ? StudyAccount.inMemory()
        : StudyAccount(supabase, userId, outbox: await openOutbox(userId));
    activeStudy = account;
    await live?.stop();
    await account.load();
    live = StudyLiveUpdates(account, onRefreshed: _refreshed)..start();
    try {
      await LibraryService.adoptDeviceLibrary(account);
    } on LibraryUnavailable {
      // The library screen reports an unreadable index; study data still opens.
    }
    final previous = account.isNew && userId != null
        ? await LegacyStudyImport.find()
        : null;
    if (mounted) legacy = previous;
    translateWaitingWords();
  }

  void _refreshed() {
    WordService.revision.value++;
    LibraryService.revision.value++;
  }

  Future<void> importLegacy(LegacyStudyImport source) async {
    final skipped = await source.importInto(activeStudy);
    if (mounted && skipped > 0) setState(() => skippedWords = skipped);
  }

  Widget page(Widget child) => MaterialApp(
    home: Scaffold(body: Center(child: child)),
  );

  @override
  Widget build(BuildContext context) => FutureBuilder<void>(
    future: ready,
    builder: (context, snapshot) {
      if (snapshot.hasError) {
        return page(
          Builder(
            builder: (context) => Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('Could not load study data.'),
                FilledButton(
                  onPressed: () => setState(() => ready = open()),
                  child: const Text('Retry'),
                ),
                TextButton(
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const LibraryScreen()),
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
