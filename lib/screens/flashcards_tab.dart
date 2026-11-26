import 'package:flutter/material.dart';

import '../data/captured_word.dart';
import '../data/library_book.dart';
import '../data/word_collection.dart';
import '../services/study_preferences.dart';
import '../services/word_service.dart';
import '../theme/app_theme.dart';
import '../theme/eink_theme.dart';
import '../widgets/adaptive_paged_body.dart';
import '../widgets/language_picker.dart';
import '../widgets/learning/study_mode_tile.dart';
import 'library_screen.dart';
import 'study_launcher.dart';

part 'flashcards_tab_view.dart';

class FlashcardsTab extends StatelessWidget {
  const FlashcardsTab({
    super.key,
    this.loadWords,
    this.loadBooks,
    this.onOpenLibrary,
  });

  final Future<List<CapturedWord>> Function()? loadWords;
  final Future<List<LibraryBook>> Function()? loadBooks;
  final VoidCallback? onOpenLibrary;

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: Colors.transparent,
    appBar: AppBar(
      title: const Text('Learning'),
      actions: const [LanguageButton()],
    ),
    body: ListView(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      children: [
        for (final mode in StudyMode.values) ...[
          StudyModeTile(
            mode: mode,
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (pickerContext) => _StudySetPicker(
                  mode: mode,
                  loadWords: loadWords ?? WordService.load,
                  onOpenLibrary: () {
                    if (onOpenLibrary != null) {
                      Navigator.pop(pickerContext);
                      onOpenLibrary!();
                    } else {
                      Navigator.push(
                        pickerContext,
                        MaterialPageRoute(
                          builder: (_) => LibraryScreen(loadBooks: loadBooks),
                        ),
                      );
                    }
                  },
                ),
              ),
            ),
          ),
          const Divider(height: 1),
        ],
      ],
    ),
  );
}
