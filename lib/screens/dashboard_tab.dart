import 'package:flutter/material.dart';

import '../data/captured_word.dart';
import '../data/library_book.dart';
import '../services/library_service.dart';
import '../services/word_service.dart';
import '../theme/app_theme.dart';
import '../utils/plural.dart';
import 'library_screen.dart';
import 'login_screen.dart';
import 'reader_screen.dart';
import 'review_session_screen.dart';

const _recentLimit = 6;

class DashboardTab extends StatefulWidget {
  const DashboardTab({
    super.key,
    this.onGoToTab,
    this.loadBooks,
    this.loadWords,
  });

  final void Function(int index)? onGoToTab;

  final Future<List<LibraryBook>> Function()? loadBooks;

  final Future<List<CapturedWord>> Function()? loadWords;

  @override
  State<DashboardTab> createState() => _DashboardTabState();
}

class _DashboardTabState extends State<DashboardTab> {
  List<LibraryBook>? _books;
  List<CapturedWord> _words = [];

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
    final books = await (widget.loadBooks ?? LibraryService.load)();
    final words = await (widget.loadWords ?? WordService.load)();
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
        title: const Text('Wylogować się?'),
        content: const Text('Książki i słowa zostaną na urządzeniu.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Anuluj'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Wyloguj'),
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
    final due = _words.where((w) => w.isDue).length;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Pulpit'),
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
                'Cześć',
                style: TextStyle(fontSize: 15, color: scheme.onSurfaceVariant),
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
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 20),
                child: _SectionLabel('Wróć do czytania'),
              ),
              const SizedBox(height: 12),
              _RecentShelf(books: recent, onOpen: _open),
            ],
            const SizedBox(height: 28),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: _Tile(
                          value: '$due',
                          label: 'do powtórki',
                          icon: Icons.style_outlined,
                          accent: due > 0,
                          onTap: due == 0
                              ? null
                              : () => Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => const ReviewSessionScreen(),
                                  ),
                                ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _Tile(
                          value: '${_words.length}',
                          label:
                              '${plural(_words.length, 'słowo', 'słowa', 'słów')}'
                              ' w słowniku',
                          icon: Icons.translate_outlined,
                          onTap: () => widget.onGoToTab?.call(3),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  _Tile(
                    value: '${books?.length ?? 0}',
                    label:
                        '${plural(books?.length ?? 0, 'książka', 'książki', 'książek')}'
                        ' na półce',
                    icon: Icons.library_books_outlined,
                    wide: true,
                    onTap: () => widget.onGoToTab?.call(1),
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
        tooltip: 'Konto',
        offset: const Offset(0, 48),
        onSelected: (value) {
          if (value == 'logout') onLogout();
          if (value == 'settings') {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Ustawienia dodamy później.')),
            );
          }
        },
        itemBuilder: (context) => const [
          PopupMenuItem(
            value: 'settings',
            child: ListTile(
              leading: Icon(Icons.settings_outlined),
              title: Text('Ustawienia'),
              contentPadding: EdgeInsets.zero,
            ),
          ),
          PopupMenuItem(
            value: 'logout',
            child: ListTile(
              leading: Icon(Icons.logout),
              title: Text('Wyloguj'),
              contentPadding: EdgeInsets.zero,
            ),
          ),
        ],
        child: CircleAvatar(
          radius: 17,
          backgroundColor: rubric.withValues(alpha: 0.16),
          child: Text(
            'S',
            style: TextStyle(
              color: rubric,
              fontWeight: FontWeight.w700,
              fontSize: 15,
            ),
          ),
        ),
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    return Text(
      label.toUpperCase(),
      style: TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w700,
        letterSpacing: 0.8,
        color: Theme.of(context).colorScheme.onSurfaceVariant,
      ),
    );
  }
}

class _RecentShelf extends StatelessWidget {
  const _RecentShelf({required this.books, required this.onOpen});

  final List<LibraryBook> books;
  final Future<void> Function(LibraryBook book) onOpen;

  @override
  Widget build(BuildContext context) {
    const gap = 14.0;
    const sidePadding = 20.0;
    final width = MediaQuery.of(context).size.width;
    final itemWidth = ((width - sidePadding * 2 - gap * 2) / 3).clamp(96.0, 132.0);

    return SizedBox(
      height: itemWidth * 1.45 + 76,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: sidePadding),
        itemCount: books.length,
        separatorBuilder: (_, _) => const SizedBox(width: gap),
        itemBuilder: (context, i) => _RecentBook(
          book: books[i],
          width: itemWidth,
          onOpen: () => onOpen(books[i]),
        ),
      ),
    );
  }
}

class _RecentBook extends StatelessWidget {
  const _RecentBook({
    required this.book,
    required this.width,
    required this.onOpen,
  });

  final LibraryBook book;
  final double width;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return SizedBox(
      width: width,
      child: InkWell(
        onTap: onOpen,
        borderRadius: BorderRadius.circular(10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            BookCover(book: book, width: width, height: width * 1.45),
            const SizedBox(height: 10),
            Text(
              book.title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                height: 1.25,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              book.lastOpenedAt == null
                  ? 'nieczytane'
                  : '${book.percentRead}%',
              style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
            ),
          ],
        ),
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

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Zacznij od książki',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 6),
            Text(
              'Bez niej nie ma czego łapać.',
              style: TextStyle(color: scheme.onSurfaceVariant),
            ),
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: onAdd,
              icon: const Icon(Icons.add),
              label: const Text('Dodaj EPUB'),
            ),
          ],
        ),
      ),
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({
    required this.value,
    required this.label,
    required this.icon,
    this.onTap,
    this.accent = false,
    this.wide = false,
  });

  final String value;
  final String label;
  final IconData icon;
  final VoidCallback? onTap;
  final bool accent;
  final bool wide;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: wide
              ? Row(
                  children: [
                    Icon(icon, color: scheme.onSurfaceVariant),
                    const SizedBox(width: 14),
                    Text(
                      value,
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        label,
                        style: TextStyle(color: scheme.onSurfaceVariant),
                      ),
                    ),
                    if (onTap != null)
                      Icon(Icons.chevron_right, color: scheme.onSurfaceVariant),
                  ],
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(icon, color: scheme.onSurfaceVariant, size: 20),
                    const SizedBox(height: 12),
                    Text(
                      value,
                      style: TextStyle(
                        fontSize: 30,
                        fontWeight: FontWeight.w700,
                        height: 1,
                        color: accent ? rubric : scheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      label,
                      style: TextStyle(
                        fontSize: 13,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}
