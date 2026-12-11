import 'package:flutter/material.dart';

import '../../services/study_account.dart';
import '../../services/translation_queue.dart';
import '../../services/word_service.dart';
import '../../utils/plural.dart';

class WaitingTranslations extends StatefulWidget {
  const WaitingTranslations({super.key});

  @override
  State<WaitingTranslations> createState() => _WaitingTranslationsState();
}

class _WaitingTranslationsState extends State<WaitingTranslations> {
  bool _busy = false;
  bool _failed = false;

  Future<void> _retry() async {
    setState(() {
      _busy = true;
      _failed = false;
    });
    await syncThenTranslate();
    await translationQueue.retry();
    if (!mounted) return;
    setState(() {
      _busy = false;
      _failed = true;
    });
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([
      WordService.revision,
      activeStudy.outbox,
      syncProblem,
    ]),
    builder: (context, _) {
      final waiting = activeStudy.words
          .where((word) => word.needsTranslation)
          .length;
      final offline = activeStudy.outbox?.words.length ?? 0;
      final problem = syncProblem.value;
      if (waiting == 0 && offline == 0 && problem == null) {
        return const SizedBox.shrink();
      }
      return Wrap(
        alignment: WrapAlignment.center,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 8,
        children: [
          if (problem != null) Text(problem),
          if (offline > 0)
            Text('${counted(offline, 'word')} waiting for connection'),
          if (waiting > 0)
            Text('${counted(waiting, 'word')} waiting for translation'),
          if (_failed) const Text('Could not translate. Try later.'),
          TextButton(
            onPressed: _busy ? null : _retry,
            child: Text(_busy ? 'Translating…' : 'Try again'),
          ),
        ],
      );
    },
  );
}
