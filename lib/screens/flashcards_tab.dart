import 'package:flutter/material.dart';

import '../data/captured_word.dart';
import '../data/library_book.dart';
import '../data/set_catalog.dart';
import '../data/word_collection.dart';
import '../services/library_service.dart';
import '../services/study_preferences.dart';
import '../widgets/sets/collection_cover.dart';
import '../widgets/sets/set_catalog_rows.dart';
import '../theme/app_theme.dart';
import '../widgets/catalog_search.dart';
import '../theme/eink_theme.dart';
import '../utils/plural.dart';
import '../widgets/adaptive_paged_body.dart';
import '../widgets/learning/study_mode_tile.dart';
import '../widgets/learning/waiting_translations.dart';
import 'library_screen.dart';
import 'study_launcher.dart';
import '../app/study_scope.dart';
import '../services/study.dart';

part 'flashcards_tab_view.dart';
part 'recent_study_sets.dart';
part 'recent_study_set_card.dart';
part 'study_set_picker_rows.dart';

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
      onTap: () {
        StudyScope.of(context).translateWaiting();
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (pickerContext) => _StudySetPicker(
              mode: mode,
              loadWords: loadWords ?? StudyScope.of(context).words.load,
              loadBooks:
                  loadBooks ??
                  () => LibraryService.load(StudyScope.of(context).account),
              onOpenLibrary: () {
                if (onOpenLibrary != null) Navigator.pop(pickerContext);
                _openLibrary(context);
              },
            ),
          ),
        );
      },
    );
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
        children: [
          Text(
            'Choose an activity',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: bookFont,
              fontSize: 26,
              fontWeight: FontWeight.w600,
              color: paperInk(context, ink),
            ),
          ),
          const SizedBox(height: 14),
          LayoutBuilder(
            builder: (context, constraints) {
              final width = constraints.maxWidth;
              final scale = MediaQuery.textScalerOf(context).scale(16) / 16;
              final minWidth = 190 * scale.clamp(1.0, 1.6);
              final paper = isEink(context);
              final gap = paper ? 8.0 : 14.0;
              if (width >= 3 * minWidth + 2 * gap) {
                return IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: gap,
                    children: [
                      for (final mode in StudyMode.values)
                        Expanded(child: tile(mode)),
                    ],
                  ),
                );
              }
              final columns = width >= 2 * minWidth + gap ? 2 : 1;
              const modes = StudyMode.values;
              Widget pair(List<StudyMode> row) => IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: gap,
                  children: [
                    for (final mode in row) Expanded(child: tile(mode)),
                    if (row.length == 1) const Spacer(),
                  ],
                ),
              );
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: gap,
                children: [
                  if (columns == 1)
                    for (final mode in modes) tile(mode, landscape: true)
                  else
                    for (var i = 0; i < modes.length; i += 2)
                      if (i + 1 < modes.length)
                        pair([modes[i], modes[i + 1]])
                      else if (paper)
                        tile(modes[i], landscape: true)
                      else
                        pair([modes[i]]),
                ],
              );
            },
          ),
          const WaitingTranslations(),
          SizedBox(height: isEink(context) ? 8 : 20),
          const Divider(height: 1),
          SizedBox(height: isEink(context) ? 8 : 16),
          _RecentStudySets(
            load: loadWords ?? StudyScope.of(context).words.load,
            loadBooks:
                loadBooks ??
                () => LibraryService.load(StudyScope.of(context).account),
            onOpenLibrary: () => _openLibrary(context),
          ),
        ],
      ),
    );
  }
}
