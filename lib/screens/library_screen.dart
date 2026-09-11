import 'dart:io';

import 'package:flutter/material.dart';

import '../data/library_book.dart';
import '../services/library_service.dart';
import '../theme/app_theme.dart';
import '../widgets/empty_art.dart';
import 'reader_screen.dart';

class LibraryScreen extends StatefulWidget {
  const LibraryScreen({super.key, this.loadBooks});

  final Future<List<LibraryBook>> Function()? loadBooks;

  @override
  State<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends State<LibraryScreen> {
  List<LibraryBook>? _books;
  bool _importing = false;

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

  Future<void> _import() async {
    setState(() => _importing = true);
    final result = await LibraryService.importEpub();
    if (!mounted) return;
    setState(() => _importing = false);

    if (result.cancelled) return;

    if (result.error != null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(result.error!)));
      return;
    }

    await _reload();
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text('Added "${result.book!.title}".')));
  }

  Future<void> _confirmRemove(LibraryBook book) async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Remove this book?'),
        content: Text(
          '"${book.title}" leaves the shelf with its reading progress. '
          'Saved words stay.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Remove'),
          ),
        ],
      ),
    );

    if (yes != true) return;
    await LibraryService.remove(book);
    await _reload();
  }

  @override
  Widget build(BuildContext context) {
    final books = _books;

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(title: const Text('Library')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _importing ? null : _import,
        icon: _importing
            ? const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : const Icon(Icons.add),
        label: Text(_importing ? 'Loading…' : 'Add EPUB'),
      ),
      body: switch (books) {
        null => const Center(child: CircularProgressIndicator()),
        [] => const _EmptyShelf(),
        _ => RefreshIndicator(
          onRefresh: _reload,
          child: ListView.separated(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 96),
            itemCount: books.length,
            separatorBuilder: (_, _) => const SizedBox(height: 12),
            itemBuilder: (context, i) => _BookCard(
              book: books[i],
              onOpen: () async {
                await Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => ReaderScreen(book: books[i]),
                  ),
                );
                await _reload();
              },
              onRemove: () => _confirmRemove(books[i]),
            ),
          ),
        ),
      },
    );
  }
}

class _BookCard extends StatelessWidget {
  const _BookCard({
    required this.book,
    required this.onOpen,
    required this.onRemove,
  });

  final LibraryBook book;
  final VoidCallback onOpen;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Card(
      child: InkWell(
        onTap: onOpen,
        onLongPress: onRemove,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              BookCover(book: book, width: 68, height: 100),
              const SizedBox(width: 20),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      book.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontFamily: bookFont,
                        fontSize: 18,
                        fontWeight: FontWeight.w400,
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
                    const SizedBox(height: 10),
                    LinearProgressIndicator(
                      value: (book.percentRead / 100).clamp(0.0, 1.0),
                      minHeight: 3,
                      borderRadius: BorderRadius.circular(3),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      book.lastChapter == 0
                          ? '${book.chapterCount} chapters'
                          : '${book.percentRead}% · chapter '
                                '${book.lastChapter + 1} of ${book.chapterCount}',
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
        ),
      ),
    );
  }
}

const _coverPalette = [coral, teal, sun, sky];

Color coverColour(String title) =>
    _coverPalette[title.hashCode.abs() % _coverPalette.length];

class BookCover extends StatelessWidget {
  const BookCover({
    super.key,
    required this.book,
    required this.width,
    required this.height,
  });

  final LibraryBook book;
  final double width;
  final double height;

  @override
  Widget build(BuildContext context) {
    final path = book.coverPath;
    final radius = BorderRadius.circular(5);

    final shadow = [
      BoxShadow(
        color: ink.withValues(alpha: 0.18),
        blurRadius: 14,
        offset: const Offset(0, 6),
      ),
    ];

    if (path != null && File(path).existsSync()) {
      return Container(
        width: width,
        height: height,
        decoration: BoxDecoration(borderRadius: radius, boxShadow: shadow),
        child: ClipRRect(
          borderRadius: radius,
          child: Image.file(
            File(path),
            width: width,
            height: height,
            fit: BoxFit.cover,
          ),
        ),
      );
    }

    final color = coverColour(book.title);
    final letter = book.title.trim().isEmpty
        ? '?'
        : book.title.trim().characters.first.toUpperCase();

    return Container(
      width: width,
      height: height,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: color,
        borderRadius: radius,
        boxShadow: shadow,
      ),
      child: Text(
        letter,
        style: TextStyle(
          fontFamily: bookFont,
          fontSize: width * 0.5,
          fontWeight: FontWeight.w700,
          color: page,
        ),
      ),
    );
  }
}

class _EmptyShelf extends StatelessWidget {
  const _EmptyShelf();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const EmptyArt(
              asset: 'assets/icons/icons8-read-pulsar-gradient/icons8-read-144.svg',
              fallback: Icons.library_books_outlined,
              size: 96,
            ),
            const SizedBox(height: 20),
            const Text(
              'Your shelf is empty',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            Text(
              'Add your first EPUB.',
              style: TextStyle(color: scheme.onSurfaceVariant),
            ),
          ],
        ),
      ),
    );
  }
}
