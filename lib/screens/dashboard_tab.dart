import 'package:flutter/material.dart';

import '../data/captured_word.dart';
import '../data/library_book.dart';
import '../services/library_service.dart';
import '../services/word_service.dart';
import '../theme/app_theme.dart';
import '../theme/compact_theme.dart';
import '../theme/eink_theme.dart';
import '../theme/surface_layout.dart';
import '../widgets/home/tablet_dashboard.dart';
import '../widgets/home/dashboard_cards.dart';
import '../widgets/playful.dart';
import '../widgets/home/dashboard_header.dart';
import '../widgets/home/activity_calendar.dart';
import 'reader_screen.dart';
import 'typing_review_screen.dart';
import 'profile_settings_screen.dart';

part 'dashboard_tab_phone.dart';

class DashboardTab extends StatefulWidget {
  const DashboardTab({
    super.key,
    this.onGoToTab,
    this.loadBooks,
    this.loadWords,
    this.onSignOut,
  });
  final ValueChanged<int>? onGoToTab;
  final Future<List<LibraryBook>> Function()? loadBooks;
  final Future<List<CapturedWord>> Function()? loadWords;
  final Future<void> Function()? onSignOut;

  @override
  State<DashboardTab> createState() => _DashboardTabState();
}

class _DashboardTabState extends State<DashboardTab> {
  List<LibraryBook>? _books;
  List<CapturedWord>? _words;

  @override
  void initState() {
    super.initState();
    _reload();
    LibraryService.revision.addListener(_reload);
    WordService.revision.addListener(_reload);
  }

  @override
  void dispose() {
    LibraryService.revision.removeListener(_reload);
    WordService.revision.removeListener(_reload);
    super.dispose();
  }

  Future<void> _reload() async {
    final booksFuture = (widget.loadBooks ?? LibraryService.load)();
    final wordsFuture = (widget.loadWords ?? WordService.load)();
    final books = await booksFuture;
    final words = await wordsFuture;
    if (mounted) {
      setState(() {
        _books = books;
        _words = words;
      });
    }
  }

  Future<void> _open(LibraryBook book) async {
    await LibraryService.markOpened(book);
    if (!mounted) return;
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => ReaderScreen(book: book)),
    );
    await _reload();
  }

  Future<void> _logout() async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Sign out?'),
        content: const Text('Books and words stay on this device.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Sign out'),
          ),
        ],
      ),
    );
    if (yes != true || !mounted) return;
    try {
      await widget.onSignOut?.call();
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not sign out. Please try again.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final recent = LibraryService.byRecentlyRead(_books ?? []);
    final activity = recentActivity(
      books: _books ?? const [],
      words: _words ?? const [],
    );
    final header = DashboardHeader(
      onSettings: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const ProfileSettingsScreen()),
      ),
      onLogout: _logout,
    );
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        bottom: false,
        child: isEink(context) || isTabletSurface(context)
            ? TabletDashboard(
                header: header,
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
                  MaterialPageRoute(builder: (_) => const TypingReviewScreen()),
                ),
                onRefresh: _reload,
                activity: activity,
              )
            : _PhoneDashboard(
                header: header,
                books: _books,
                recent: recent,
                activity: activity,
                onRefresh: _reload,
                onGoToTab: widget.onGoToTab,
                onOpen: _open,
              ),
      ),
    );
  }
}
