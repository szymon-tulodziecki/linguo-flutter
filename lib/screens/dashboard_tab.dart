import 'package:material_ui/material_ui.dart';

import '../data/captured_word.dart';
import '../data/library_book.dart';
import '../services/library_service.dart';
import '../theme/app_theme.dart';
import '../theme/compact_theme.dart';
import '../theme/eink_theme.dart';
import '../theme/surface_layout.dart';
import '../widgets/home/tablet_dashboard.dart';
import '../widgets/home/dashboard_cards.dart';
import '../widgets/playful.dart';
import '../widgets/home/study_calendar.dart';
import 'reader_screen.dart';
import 'study_launcher.dart';
import 'typing_review_screen.dart';
import '../app/study_scope.dart';
import '../services/study.dart';
import '../services/study_account.dart';

part 'dashboard_tab_phone.dart';

class DashboardTab extends StatefulWidget {
  const DashboardTab({
    super.key,
    this.onGoToTab,
    this.loadBooks,
    this.loadWords,
  });
  final ValueChanged<int>? onGoToTab;
  final Future<List<LibraryBook>> Function()? loadBooks;
  final Future<List<CapturedWord>> Function()? loadWords;

  @override
  State<DashboardTab> createState() => _DashboardTabState();
}

class _DashboardTabState extends State<DashboardTab> {
  late final Study _study = StudyScope.of(context);
  List<LibraryBook>? _books;
  List<CapturedWord>? _words;

  @override
  void initState() {
    super.initState();
    _reload();
    LibraryService.revision.addListener(_reload);
    _study.words.revision.addListener(_reload);
  }

  @override
  void dispose() {
    LibraryService.revision.removeListener(_reload);
    _study.words.revision.removeListener(_reload);
    super.dispose();
  }

  Future<void> _reload() async {
    final booksFuture =
        (widget.loadBooks ?? () => LibraryService.load(_study.account))();
    final wordsFuture = (widget.loadWords ?? _study.words.load)();
    List<LibraryBook> books;
    try {
      books = await booksFuture;
    } on LibraryUnavailable {
      books = const [];
    }
    final words = await wordsFuture;
    if (mounted) {
      setState(() {
        _books = books;
        _words = words;
      });
    }
  }

  Future<void> _open(LibraryBook book) async {
    try {
      await LibraryService.markOpened(_study.account, book);
    } on Object {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not save reading progress.')),
        );
      }
    }
    if (!mounted) return;
    await Navigator.push(
      context,
      MaterialPageRoute<void>(builder: (_) => ReaderScreen(book: book)),
    );
    await _reload();
  }

  @override
  Widget build(BuildContext context) {
    final recent = LibraryService.byRecentlyRead(_books ?? []);
    final calendar = StudyCalendar(
      books: _books ?? const [],
      words: _words,
      loadHistory: _study.account.loadActivity,
      onPractise: (words) => launchPlan(context, words),
    );
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        bottom: false,
        child: isEink(context) || isTabletSurface(context)
            ? TabletDashboard(
                loading: _books == null,
                book: recent.isEmpty ? null : recent.first,
                onRead: () {
                  if (recent.isNotEmpty) _open(recent.first);
                },
                onLibrary: () => widget.onGoToTab?.call(1),
                onLearn: () => widget.onGoToTab?.call(2),
                onSets: () => widget.onGoToTab?.call(3),
                onTyping: () => Navigator.push(
                  context,
                  MaterialPageRoute<void>(
                    builder: (_) => const TypingReviewScreen(),
                  ),
                ),
                onRefresh: _reload,
                calendar: calendar,
              )
            : _PhoneDashboard(
                books: _books,
                recent: recent,
                calendar: calendar,
                onRefresh: _reload,
                onGoToTab: widget.onGoToTab,
                onOpen: _open,
              ),
      ),
    );
  }
}
