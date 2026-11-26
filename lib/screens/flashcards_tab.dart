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
part 'learning_progress.dart';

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

  void _openLibrary(BuildContext context) {
    if (onOpenLibrary != null) {
      onOpenLibrary!();
    } else {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => LibraryScreen(loadBooks: loadBooks)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    Widget tile(StudyMode mode, {bool landscape = false}) => StudyModeTile(
      mode: mode,
      landscape: landscape,
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(
          builder: (pickerContext) => _StudySetPicker(
            mode: mode,
            loadWords: loadWords ?? WordService.load,
            onOpenLibrary: () {
              if (onOpenLibrary != null) Navigator.pop(pickerContext);
              _openLibrary(context);
            },
          ),
        ),
      ),
    );
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: const Text('Learning'),
        actions: const [LanguageButton()],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        children: [
          LayoutBuilder(
            builder: (context, constraints) {
              final scale = MediaQuery.textScalerOf(context).scale(16) / 16;
              if (constraints.maxWidth >= 530 * scale.clamp(1, 1.4)) {
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (final mode in StudyMode.values) ...[
                      if (mode != StudyMode.typing) const SizedBox(width: 16),
                      Expanded(child: tile(mode)),
                    ],
                  ],
                );
              }
              if (constraints.maxWidth < 340 * scale || isEink(context)) {
                return Column(
                  children: [
                    for (final mode in StudyMode.values)
                      tile(mode, landscape: true),
                  ],
                );
              }
              return Column(
                children: [
                  tile(StudyMode.typing, landscape: true),
                  const SizedBox(height: 12),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: tile(StudyMode.flashcards)),
                      const SizedBox(width: 12),
                      Expanded(child: tile(StudyMode.quiz)),
                    ],
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 20),
          const Divider(height: 1),
          const SizedBox(height: 16),
          _LearningProgress(
            load: loadWords ?? WordService.load,
            onOpenLibrary: () => _openLibrary(context),
          ),
        ],
      ),
    );
  }
}
