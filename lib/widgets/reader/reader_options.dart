import 'package:flutter/material.dart';

import '../../services/word_capture.dart';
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
    builder: (context, _) => PopupMenuButton<String>(
      tooltip: 'Reader options',
      icon: const Icon(Icons.more_horiz, size: 22),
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
      itemBuilder: (_) => [
        PopupMenuItem(
          value: 'undo',
          enabled: capture.canUndo,
          child: const ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Icon(Icons.undo),
            title: Text('Undo last saved word'),
          ),
        ),
        const PopupMenuItem(
          value: 'languages',
          child: ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Icon(Icons.translate),
            title: Text('Translation languages'),
          ),
        ),
        const PopupMenuDivider(),
        const PopupMenuItem(
          enabled: false,
          child: Text(
            'Capture mode: triple-tap a word to save it. '
            'Triple-tap the highlight again to undo. '
            'Undo removes words added during this reading session from the book’s sets.',
          ),
        ),
      ],
    ),
  );
}
