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
      constraints: const BoxConstraints(minWidth: 250, maxWidth: 280),
      onSelected: (value) {
        if (value == 'undo') {
          capture.undoLast();
        } else if (value == 'languages') {
          showLanguagePicker(
            context,
            bookId: bookId,
            bookLanguage: bookLanguage,
          );
        }
      },
      itemBuilder: (context) => [
        PopupMenuItem(
          value: 'undo',
          enabled: capture.canUndo,
          height: 54,
          child: AppMenuRow(
            enabled: capture.canUndo,
            icon: Icons.undo_rounded,
            label: 'Undo last saved word',
          ),
        ),
        const PopupMenuItem(
          value: 'languages',
          height: 54,
          child: AppMenuRow(
            icon: Icons.translate_rounded,
            label: 'Translation languages',
            trailing: Icons.arrow_forward_rounded,
          ),
        ),
        const PopupMenuDivider(height: 1),
        PopupMenuItem(
          enabled: false,
          child: Text(
            'Capture: triple-tap a word.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ),
      ],
    ),
  );
}
