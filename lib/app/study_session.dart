import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../services/study_account.dart';
import '../screens/library_screen.dart';
import '../services/legacy_study_import.dart';

class StudySession extends StatefulWidget {
  const StudySession({super.key, required this.userId, required this.child});
  final String? userId;
  final Widget child;

  @override
  State<StudySession> createState() => _StudySessionState();
}

class _StudySessionState extends State<StudySession> {
  LegacyStudyImport? legacy;
  late Future<void> ready = open();
  Future<void> open() async {
    final account = widget.userId == null
        ? StudyAccount.guest()
        : StudyAccount(Supabase.instance.client, widget.userId);
    activeStudy = account;
    await account.load();
    final previous = account.isNew && widget.userId != null
        ? await LegacyStudyImport.find()
        : null;
    if (mounted) {
      legacy = previous;
    }
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<void>(
    future: ready,
    builder: (context, snapshot) {
      if (snapshot.hasError) {
        return MaterialApp(
          home: Scaffold(
            body: Center(
              child: Builder(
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
                        MaterialPageRoute(
                          builder: (_) => const LibraryScreen(),
                        ),
                      ),
                      child: const Text('Read downloaded books'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      }
      if (snapshot.connectionState != ConnectionState.done) {
        return const MaterialApp(
          home: Scaffold(body: Center(child: CircularProgressIndicator())),
        );
      }
      final source = legacy;
      if (source != null) {
        return MaterialApp(
          home: Scaffold(
            body: Center(
              child: AlertDialog(
                title: const Text('Import study data from this device?'),
                content: const Text(
                  'Move the vocabulary, sets and study preferences saved by the previous version to your current account.',
                ),
                actions: [
                  TextButton(
                    onPressed: () => setState(() => legacy = null),
                    child: const Text('Skip'),
                  ),
                  FilledButton(
                    onPressed: () => setState(() {
                      ready = source.importInto(activeStudy);
                      legacy = null;
                    }),
                    child: const Text('Import'),
                  ),
                ],
              ),
            ),
          ),
        );
      }
      return widget.child;
    },
  );
}
