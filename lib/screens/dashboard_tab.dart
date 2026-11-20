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
import '../widgets/home/eink_dashboard.dart';
import '../widgets/home/activity_calendar.dart';
import 'login_screen.dart';
import 'reader_screen.dart';
import 'typing_review_screen.dart';
import 'profile_settings_screen.dart';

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
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (_) => false,
    );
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
        child: isEink(context)
            ? EinkDashboard(
                header: header,
                book: recent.isEmpty ? null : recent.first,
                loading: _books == null,
                onRead: () {
                  if (recent.isNotEmpty) _open(recent.first);
                },
                onLibrary: () => widget.onGoToTab?.call(1),
                onLearn: () => widget.onGoToTab?.call(2),
                onTyping: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const TypingReviewScreen()),
                ),
                onSets: () => widget.onGoToTab?.call(3),
                activity: activity,
              )
            : isTabletSurface(context)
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
            : RefreshIndicator(
                onRefresh: _reload,
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(24, 20, 24, 36),
                  children: [
                    header,
                    const SizedBox(height: 32),
                    const Eyebrow('YOUR DAILY CHAPTER'),
                    const SizedBox(height: 10),
                    Text(
                      'A little reading.\nA wider world.',
                      style: TextStyle(
                        fontFamily: bookFont,
                        fontSize: roomy(context, 34.0, 46.0),
                        height: 1.22,
                        letterSpacing: -1,
                        color: ink,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Discover a story. Make its words your own.',
                      style: TextStyle(
                        color: slate,
                        fontSize: roomy(context, 15.0, 18.0),
                        height: 1.5,
                      ),
                    ),
                    const SizedBox(height: 24),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(18),
                      child: SizedBox(
                        height: roomy(context, 200.0, 260.0),
                        width: double.infinity,
                        child: Image.asset(
                          'assets/illustrations/home-reading-nook.png',
                          fit: BoxFit.cover,
                          semanticLabel:
                              'A quiet reading chair beside an open book',
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                    if (_books == null)
                      const LinearProgressIndicator()
                    else if (recent.isEmpty)
                      StartCard(onAdd: () => widget.onGoToTab?.call(1))
                    else
                      ContinueCard(
                        book: recent.first,
                        onOpen: () => _open(recent.first),
                      ),
                    const SizedBox(height: 32),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Make it stick',
                            style: TextStyle(
                              fontFamily: bookFont,
                              fontSize: roomy(context, 23.0, 30.0),
                              color: ink,
                            ),
                          ),
                        ),
                        IconButton(
                          tooltip: 'Your learning',
                          onPressed: () => widget.onGoToTab?.call(2),
                          icon: const Icon(Icons.arrow_forward_rounded),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Small sessions. Words that stay with you.',
                      style: TextStyle(color: slate, height: 1.5),
                    ),
                    const SizedBox(height: 18),
                    LayoutBuilder(
                      builder: (context, constraints) {
                        final cards = [
                          PracticeCard(
                            icon: Icons.style_outlined,
                            title: 'Flashcards',
                            subtitle: 'Turn recognition into recall.',
                            label: 'Review words',
                            onTap: () => widget.onGoToTab?.call(2),
                          ),
                          PracticeCard(
                            icon: Icons.keyboard_alt_outlined,
                            title: 'Type it out',
                            subtitle: 'Find the word from memory.',
                            label: 'Practise writing',
                            onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => const TypingReviewScreen(),
                              ),
                            ),
                          ),
                        ];
                        if (constraints.maxWidth < 360) {
                          return Column(
                            children: [
                              cards[0],
                              const SizedBox(height: 12),
                              cards[1],
                            ],
                          );
                        }
                        return Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(child: cards[0]),
                            const SizedBox(width: 14),
                            Expanded(child: cards[1]),
                          ],
                        );
                      },
                    ),
                    const SizedBox(height: 16),
                    Glass(
                      onTap: () => widget.onGoToTab?.call(3),
                      child: const Row(
                        children: [
                          Icon(
                            Icons.collections_bookmark_outlined,
                            color: teal,
                            size: 22,
                          ),
                          SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Your word collections',
                                  style: TextStyle(fontWeight: FontWeight.w700),
                                ),
                                SizedBox(height: 3),
                                Text(
                                  'A little of every book, saved.',
                                  style: TextStyle(color: slate, fontSize: 13),
                                ),
                              ],
                            ),
                          ),
                          Icon(
                            Icons.arrow_forward_rounded,
                            size: 18,
                            color: slate,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                    ActivityCalendar(days: activity),
                  ],
                ),
              ),
      ),
    );
  }
}
