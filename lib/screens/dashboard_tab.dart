import 'package:flutter/material.dart';

import '../data/library_book.dart';
import '../services/library_service.dart';
import '../theme/app_theme.dart';
import 'library_screen.dart';
import 'login_screen.dart';
import '../widgets/empty_art.dart';
import '../widgets/playful.dart';
import 'reader_screen.dart';
import 'typing_review_screen.dart';

const _recentLimit = 6;

class DashboardTab extends StatefulWidget {
  const DashboardTab({super.key, this.onGoToTab, this.loadBooks});

  final void Function(int index)? onGoToTab;

  final Future<List<LibraryBook>> Function()? loadBooks;

  @override
  State<DashboardTab> createState() => _DashboardTabState();
}

class _DashboardTabState extends State<DashboardTab> {
  List<LibraryBook>? _books;

  @override
  void initState() {
    super.initState();
    _reload();
    LibraryService.revision.addListener(_reload);
  }

  @override
  void dispose() {
    LibraryService.revision.removeListener(_reload);
    super.dispose();
  }

  Future<void> _reload() async {
    final books = await (widget.loadBooks ?? LibraryService.load)();
    if (mounted) setState(() => _books = books);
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
    final scheme = Theme.of(context).colorScheme;
    final books = _books;
    final recent = books == null
        ? <LibraryBook>[]
        : LibraryService.byRecentlyRead(books).take(_recentLimit).toList();

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: const Text('Home'),
        actions: [_AccountMenu(onLogout: _logout)],
      ),
      body: RefreshIndicator(
        onRefresh: _reload,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(0, 8, 0, 32),
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Text(
                'Hi',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ),
            const SizedBox(height: 20),
            if (recent.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: _StartCard(
                  onAdd: () async {
                    await Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const LibraryScreen()),
                    );
                    await _reload();
                  },
                ),
              )
            else ...[
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: _ContinueBanner(books: recent, onOpen: _open),
              ),
            ],
            const SizedBox(height: 28),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                children: [
                  Expanded(
                    child: _FeatureCard(
                      illustration: 'assets/icons/icons8-read-pulsar-gradient/icons8-read-144.svg',
                      fallback: Icons.menu_book_outlined,
                      title: 'Read',
                      subtitle: 'Pick up where you left off',
                      tint: teal,
                      onTap: recent.isEmpty
                          ? () => widget.onGoToTab?.call(1)
                          : () => _open(recent.first),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _FeatureCard(
                      illustration: 'assets/icons/icons8-keyboard-pulsar-gradient/icons8-keyboard-144.svg',
                      fallback: Icons.keyboard_alt_outlined,
                      title: 'Type it out',
                      subtitle: 'Write each word from memory',
                      tint: coral,
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const TypingReviewScreen(),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                children: [
                  Expanded(
                    child: _FeatureCard(
                      illustration: 'assets/icons/icons8-tarot-cards-pulsar-gradient/icons8-tarot-cards-144.svg',
                      fallback: Icons.style_outlined,
                      title: 'Flashcards',
                      subtitle: 'Recognise, then recall',
                      tint: sun,
                      onTap: () => widget.onGoToTab?.call(2),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _FeatureCard(
                      illustration: 'assets/icons/icons8-folder-pulsar-gradient/icons8-folder-144.svg',
                      fallback: Icons.folder_copy_outlined,
                      title: 'Sets',
                      subtitle: 'One per book',
                      tint: sky,
                      onTap: () => widget.onGoToTab?.call(3),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AccountMenu extends StatelessWidget {
  const _AccountMenu({required this.onLogout});

  final VoidCallback onLogout;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 12),
      child: PopupMenuButton<String>(
        tooltip: 'Account',
        offset: const Offset(0, 48),
        onSelected: (value) {
          if (value == 'logout') onLogout();
          if (value == 'settings') {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Settings come later.')),
            );
          }
        },
        itemBuilder: (context) => const [
          PopupMenuItem(
            value: 'settings',
            child: ListTile(
              leading: Icon(Icons.settings_outlined),
              title: Text('Settings'),
              contentPadding: EdgeInsets.zero,
            ),
          ),
          PopupMenuItem(
            value: 'logout',
            child: ListTile(
              leading: Icon(Icons.logout),
              title: Text('Sign out'),
              contentPadding: EdgeInsets.zero,
            ),
          ),
        ],
        child: const EmptyArt(
          asset:
              'assets/icons/icons8-test-account-pulsar-gradient/'
              'icons8-test-account-96.svg',
          fallback: Icons.account_circle_outlined,
          size: 52,
        ),
      ),
    );
  }
}

class _ContinueBanner extends StatelessWidget {
  const _ContinueBanner({required this.books, required this.onOpen});

  final List<LibraryBook> books;
  final Future<void> Function(LibraryBook book) onOpen;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth > 620;
        final panel = _ResumePanel(book: books.first, onOpen: onOpen);
        final shelf = _CoverRow(books: books, onOpen: onOpen, tall: wide);

        if (!wide) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [panel, const SizedBox(height: 16), shelf],
          );
        }

        return IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(flex: 5, child: panel),
              const SizedBox(width: 16),
              Expanded(flex: 4, child: shelf),
            ],
          ),
        );
      },
    );
  }
}

class _ResumePanel extends StatelessWidget {
  const _ResumePanel({required this.book, required this.onOpen});

  final LibraryBook book;
  final Future<void> Function(LibraryBook book) onOpen;

  @override
  Widget build(BuildContext context) {
    final accent = coverColour(book.title);

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [accent, Color.lerp(accent, ink, 0.62)!],
        ),
        boxShadow: [
          BoxShadow(
            color: accent.withValues(alpha: 0.32),
            blurRadius: 22,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            'CONTINUE READING',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w800,
              letterSpacing: 1,
              color: Colors.white.withValues(alpha: 0.82),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            book.title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.w800,
              height: 1.15,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 18),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: book.percentRead / 100,
              minHeight: 7,
              color: Colors.white,
              backgroundColor: Colors.white24,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '${book.percentRead}% · chapter ${book.lastChapter + 1} '
            'of ${book.chapterCount}',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: Colors.white.withValues(alpha: 0.86),
            ),
          ),
          const SizedBox(height: 18),
          ChunkyButton(
            label: 'Resume',
            icon: Icons.play_arrow,
            color: Colors.white.withValues(alpha: 0.22),
            expand: false,
            onPressed: () => onOpen(book),
          ),
        ],
      ),
    );
  }
}

class _CoverRow extends StatelessWidget {
  const _CoverRow({
    required this.books,
    required this.onOpen,
    required this.tall,
  });

  final List<LibraryBook> books;
  final Future<void> Function(LibraryBook book) onOpen;
  final bool tall;

  @override
  Widget build(BuildContext context) {
    final height = tall ? 210.0 : 168.0;

    return SizedBox(
      height: height,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        clipBehavior: Clip.none,
        itemCount: books.length,
        separatorBuilder: (_, _) => const SizedBox(width: 14),
        itemBuilder: (context, i) {
          final lead = i == 0;
          final h = lead ? height : height * 0.86;
          return Align(
            alignment: Alignment.topLeft,
            child: GestureDetector(
              onTap: () => onOpen(books[i]),
              child: BookCover(book: books[i], width: h / 1.5, height: h),
            ),
          );
        },
      ),
    );
  }
}

class _StartCard extends StatelessWidget {
  const _StartCard({required this.onAdd});

  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Glass(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Start with a book',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 6),
          Text(
            'Nothing to catch without one.',
            style: TextStyle(color: scheme.onSurfaceVariant),
          ),
          const SizedBox(height: 20),
          ChunkyButton(label: 'Add EPUB', icon: Icons.add, onPressed: onAdd),
        ],
      ),
    );
  }
}

class _FeatureCard extends StatelessWidget {
  const _FeatureCard({
    required this.illustration,
    required this.title,
    required this.subtitle,
    required this.fallback,
    required this.tint,
    required this.onTap,
  });

  final String illustration;
  final String title;
  final String subtitle;
  final IconData fallback;
  final Color tint;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Glass(
      tint: tint,
      onTap: onTap,
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 18),
      child: Column(
        children: [
          SizedBox(
            height: 104,
            child: Stack(
              alignment: Alignment.center,
              children: [
                Container(
                  width: 104,
                  height: 104,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        tint.withValues(alpha: 0.42),
                        tint.withValues(alpha: 0),
                      ],
                    ),
                  ),
                ),
                EmptyArt(asset: illustration, fallback: fallback, size: 88),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 2),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 12.5, color: slate),
          ),
        ],
      ),
    );
  }
}
