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
    await translationQueue.retry();
    if (!mounted) return;
    setState(() {
      _busy = false;
      _failed = true;
    });
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    valueListenable: WordService.revision,
    builder: (context, _, _) {
      final waiting = activeStudy.words
          .where((word) => word.needsTranslation)
          .length;
      if (waiting == 0) return const SizedBox.shrink();
      return Wrap(
        alignment: WrapAlignment.center,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 8,
        children: [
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
