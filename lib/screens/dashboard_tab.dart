import 'dart:io';
import 'dart:ui';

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
    final books = _books;
    final recent = books == null
        ? <LibraryBook>[]
        : LibraryService.byRecentlyRead(books).take(_recentLimit).toList();

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          onRefresh: _reload,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(0, 8, 0, 32),
            children: [
              if (recent.isEmpty) ...[
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 18),
                  child: _Greeting(onLogout: _logout),
                ),
              ],
              if (recent.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: _StartCard(
                    onAdd: () async {
                      await Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const LibraryScreen(),
                        ),
                      );
                      await _reload();
                    },
                  ),
                )
              else ...[
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: _ContinueBanner(
                    book: recent.first,
                    onOpen: _open,
                    header: _Greeting(onLogout: _logout),
                  ),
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
  const _ContinueBanner({
    required this.book,
    required this.onOpen,
    required this.header,
  });

  final LibraryBook book;
  final Future<void> Function(LibraryBook book) onOpen;
  final Widget header;

  @override
  Widget build(BuildContext context) {
    final fallback = book.coverColor == null
        ? coverColour(book.title)
        : Color(book.coverColor!);
    final cover = book.coverPath;
    final hasCover = cover != null && File(cover).existsSync();

    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth > 620;
        final panelHeight = wide ? 218.0 : 196.0;
        const headerHeight = 46.0;
        const headerGap = 18.0;
        const inset = 18.0;
        final coverHeight = headerHeight + headerGap + panelHeight - inset;

        return SizedBox(
          height: headerHeight + headerGap + panelHeight,
          child: Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.bottomLeft,
            children: [
              Positioned(top: 0, left: 0, height: headerHeight, child: header),
              Container(
                height: panelHeight,
                width: double.infinity,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(24),
                  color: fallback,
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(24),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      if (hasCover)
                        ImageFiltered(
                          imageFilter: ImageFilter.blur(
                            sigmaX: 28,
                            sigmaY: 28,
                            tileMode: TileMode.clamp,
                          ),
                          child: Image.file(File(cover), fit: BoxFit.cover),
                        ),
                      DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.centerLeft,
                            end: Alignment.centerRight,
                            colors: [
                              ink.withValues(alpha: hasCover ? 0.62 : 0.28),
                              ink.withValues(alpha: hasCover ? 0.24 : 0.10),
                            ],
                          ),
                        ),
                      ),
                      Padding(
                        padding: EdgeInsets.fromLTRB(
                          24,
                          20,
                          coverHeight / 1.5 + 44,
                          20,
                        ),
                        child: _ResumeText(book: book, onOpen: onOpen),
                      ),
                    ],
                  ),
                ),
              ),
              Positioned(
                right: 26,
                top: 0,
                child: GestureDetector(
                  onTap: () => onOpen(book),
                  child: Container(
                    padding: const EdgeInsets.all(5),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(17),
                      color: Colors.white.withValues(alpha: 0.26),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.45),
                        width: 1.5,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: ink.withValues(alpha: 0.26),
                          blurRadius: 18,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: BookCover(
                      book: book,
                      width: coverHeight / 1.5,
                      height: coverHeight,
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _ResumeText extends StatelessWidget {
  const _ResumeText({required this.book, required this.onOpen});

  final LibraryBook book;
  final Future<void> Function(LibraryBook book) onOpen;

  @override
  Widget build(BuildContext context) {
    return Column(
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
        const SizedBox(height: 6),
        Text(
          book.title,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontSize: 25,
            fontWeight: FontWeight.w800,
            height: 1.15,
            color: Colors.white,
          ),
        ),
        const SizedBox(height: 12),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 260),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: book.percentRead / 100,
              minHeight: 7,
              color: Colors.white,
              backgroundColor: Colors.white24,
            ),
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
        const SizedBox(height: 12),
        _ResumeButton(onPressed: () => onOpen(book)),
      ],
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

class _FeatureCard extends StatefulWidget {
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
  State<_FeatureCard> createState() => _FeatureCardState();
}

class _FeatureCardState extends State<_FeatureCard> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final hsl = HSLColor.fromColor(widget.tint);
    final face = hsl
        .withSaturation((hsl.saturation * 0.62).clamp(0.0, 1.0))
        .withLightness((hsl.lightness + 0.30).clamp(0.0, 1.0))
        .toColor();
    final lip = hsl
        .withLightness((hsl.lightness + 0.06).clamp(0.0, 1.0))
        .toColor();

    return GestureDetector(
      onTapDown: (_) => setState(() => _down = true),
      onTapUp: (_) => setState(() => _down = false),
      onTapCancel: () => setState(() => _down = false),
      onTap: widget.onTap,
      child: AnimatedPadding(
        duration: const Duration(milliseconds: 70),
        padding: EdgeInsets.only(top: _down ? 6 : 0, bottom: _down ? 0 : 6),
        child: Container(
          decoration: BoxDecoration(
            color: face,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(
              color: widget.tint.withValues(alpha: 0.35),
              width: 2,
            ),
            boxShadow: _down
                ? null
                : [BoxShadow(color: lip, offset: const Offset(0, 6))],
          ),
          padding: const EdgeInsets.fromLTRB(16, 22, 16, 20),
          child: Column(
            children: [
              EmptyArt(
                asset: widget.illustration,
                fallback: widget.fallback,
                size: 88,
              ),
              const SizedBox(height: 14),
              Text(
                widget.title,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                widget.subtitle,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 13, color: slate),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ResumeButton extends StatefulWidget {
  const _ResumeButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  State<_ResumeButton> createState() => _ResumeButtonState();
}

class _ResumeButtonState extends State<_ResumeButton> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _down = true),
      onTapUp: (_) => setState(() => _down = false),
      onTapCancel: () => setState(() => _down = false),
      onTap: widget.onPressed,
      child: AnimatedPadding(
        duration: const Duration(milliseconds: 70),
        padding: EdgeInsets.only(top: _down ? 4 : 0, bottom: _down ? 0 : 4),
        child: IntrinsicWidth(
          child: Container(
            height: 58,
            constraints: const BoxConstraints(minWidth: 190),
            padding: const EdgeInsets.symmetric(horizontal: 30),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              boxShadow: _down
                  ? null
                  : const [
                      BoxShadow(color: Color(0x33000000), offset: Offset(0, 4)),
                    ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.play_arrow_rounded, color: ink, size: 22),
                const SizedBox(width: 8),
                Text(
                  'Resume',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: ink,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Greeting extends StatelessWidget {
  const _Greeting({required this.onLogout});

  final VoidCallback onLogout;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _AccountMenu(onLogout: onLogout),
        const SizedBox(width: 12),
        Text(
          'Hi Szymon!',
          style: TextStyle(
            fontSize: 21,
            fontWeight: FontWeight.w800,
            color: Theme.of(context).colorScheme.onSurface,
          ),
        ),
      ],
    );
  }
}
