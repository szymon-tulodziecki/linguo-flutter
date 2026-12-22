import 'package:material_ui/material_ui.dart';

import '../data/captured_word.dart';
import '../data/learning_path.dart';
import '../data/library_book.dart';
import '../data/set_catalog.dart';
import '../data/study_mode.dart';
import '../data/study_plan.dart';
import '../data/study_reminder.dart';
import '../data/word_collection.dart';
import '../services/library_service.dart';
import '../services/study_preferences.dart';
import '../widgets/sets/collection_welcome.dart';
import '../widgets/sets/collection_cover.dart';
import '../widgets/sets/set_catalog_rows.dart';
import '../theme/app_theme.dart';
import '../widgets/catalog_search.dart';
import '../theme/eink_theme.dart';
import '../utils/day.dart';
import '../utils/plural.dart';
import '../widgets/adaptive_paged_body.dart';
import '../widgets/learning/study_mode_button.dart';
import '../widgets/learning/study_mode_tile.dart';
import '../widgets/learning/waiting_translations.dart';
import 'library_screen.dart';
import 'study_launcher.dart';
import '../app/study_scope.dart';
import '../services/study.dart';
import '../widgets/sets/learning_frame.dart';
import '../theme/paper_surface.dart';

part 'flashcards_tab_view.dart';
part 'recent_study_sets.dart';
part 'recent_study_set_card.dart';
part 'study_set_picker_rows.dart';
part 'study_mode_grid.dart';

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
        MaterialPageRoute<void>(
          builder: (_) => LibraryScreen(loadBooks: loadBooks),
        ),
      );
    }
  }

  void _openPicker(BuildContext context, Study study, StudyMode mode) {
    study.translateWaiting();
    Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (pickerContext) => _StudySetPicker(
          mode: mode,
          loadWords: loadWords ?? study.words.load,
          loadBooks: loadBooks ?? () => LibraryService.load(study.account),
          onOpenLibrary: () {
            if (onOpenLibrary != null) Navigator.pop(pickerContext);
            _openLibrary(context);
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final study = StudyScope.of(context);
    Widget tile(StudyMode mode, {bool landscape = false}) => StudyModeTile(
      mode: mode,
      landscape: landscape,
      onTap: () => _openPicker(context, study, mode),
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
          _ModeGrid(tile: tile),
          const WaitingTranslations(),
          SizedBox(height: isEink(context) ? 8 : 20),
          const Divider(height: 1),
          SizedBox(height: isEink(context) ? 8 : 16),
          _RecentStudySets(
            load: loadWords ?? study.words.load,
            loadBooks: loadBooks ?? () => LibraryService.load(study.account),
            onOpenLibrary: () => _openLibrary(context),
          ),
        ],
      ),
    );
  }
}
