import 'package:flutter/material.dart';

import '../data/library_book.dart';
import '../data/captured_word.dart';
import '../services/word_service.dart';
import '../services/library_service.dart';
import '../theme/app_theme.dart';
import '../utils/plural.dart';
import 'library_screen.dart';
import 'login_screen.dart';
import 'reader_screen.dart';
import 'review_session_screen.dart';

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
    final reading = (books == null || books.isEmpty) ? null : books.last;
    final due = _words.where((w) => w.isDue).length;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Pulpit'),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: 'Wyloguj',
            onPressed: _logout,
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _reload,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
          children: [
            Text(
              'Cześć',
              style: TextStyle(
                fontSize: 15,
                color: scheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 20),
            if (reading != null)
              _ContinueCard(
                book: reading,
                onOpen: () async {
                  await Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => ReaderScreen(book: reading),
                    ),
                  );
                  await _reload();
                },
              )
            else
              _StartCard(
                onAdd: () async {
                  await Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const LibraryScreen()),
                  );
                  await _reload();
                },
              ),
            const SizedBox(height: 24),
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
    );
  }
}

class _ContinueCard extends StatelessWidget {
  const _ContinueCard({required this.book, required this.onOpen});

  final LibraryBook book;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                BookCover(book: book, width: 64, height: 92),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        book.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                          height: 1.25,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        book.author,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(color: scheme.onSurfaceVariant),
                      ),
                      const SizedBox(height: 12),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: LinearProgressIndicator(
                          value: book.percentRead / 100,
                          minHeight: 6,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'rozdział ${book.lastChapter + 1} z ${book.chapterCount}',
                        style: TextStyle(
                          fontSize: 12,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: onOpen,
              icon: const Icon(Icons.play_arrow),
              label: const Text('Czytaj dalej'),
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
