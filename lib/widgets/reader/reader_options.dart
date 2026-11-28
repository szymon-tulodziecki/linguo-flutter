import 'package:flutter/material.dart';

import '../../services/word_capture.dart';
import '../app_popup_menu.dart';
import '../language_picker.dart';

class ReaderOptions extends StatelessWidget {
  const ReaderOptions({
    super.key,
    required this.capture,
    required this.bookId,
    this.bookLanguage,
  });
  final WordCapture capture;
  final String bookId;
  final String? bookLanguage;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: capture,
    builder: (context, _) => AppPopupMenu(
      tooltip: 'Reader options',
      heading: 'READER',
      icon: Icons.more_horiz_rounded,
      width: 280,
      note: 'Capture: triple-tap a word.',
      actions: [
        AppMenuAction(
          icon: Icons.undo_rounded,
          label: 'Undo last saved word',
          onPressed: capture.canUndo ? capture.undoLast : null,
        ),
        AppMenuAction(
          icon: Icons.translate_rounded,
          label: 'Translation languages',
          opensScreen: true,
          onPressed: () => showLanguagePicker(
            context,
            bookId: bookId,
            bookLanguage: bookLanguage,
          ),
        ),
      ],
    ),
  );
}
