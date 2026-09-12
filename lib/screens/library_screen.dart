import 'package:flutter/material.dart';

import '../data/library_book.dart';
import '../services/library_service.dart';
import '../theme/app_theme.dart';
import '../widgets/library/library_book_card.dart';
import '../widgets/section_banner.dart';
export '../widgets/library/book_cover.dart';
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
  String _query = '';
  int _filter = 0;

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
    final visible = LibraryService.byRecentlyRead(books ?? []).where((book) {
      final matches = '${book.title} ${book.author}'.toLowerCase().contains(
        _query.toLowerCase(),
      );
      final status = book.percentRead >= 100
          ? 3
          : book.lastOpenedAt != null || book.percentRead > 0
          ? 2
          : 1;
      return matches && (_filter == 0 || _filter == status);
    }).toList();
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
      body: books == null
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _reload,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 110),
                physics: const AlwaysScrollableScrollPhysics(),
                children: [
                  const SectionBanner(
                    asset: 'assets/illustrations/library-philosopher.png',
                    title: 'A shelf worth returning to.',
                    subtitle:
                        'Good stories. New words. A little time for yourself.',
                  ),
                  const SizedBox(height: 24),
                  if (books.isEmpty) ...[
                    const Text(
                      'Your shelf is empty',
                      style: TextStyle(fontFamily: bookFont, fontSize: 25),
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      'Add your first EPUB. Your books stay on this device; tap unfamiliar words as you read to build a collection.',
                      style: TextStyle(color: slate, height: 1.5),
                    ),
                  ] else ...[
                    TextField(
                      onChanged: (value) => setState(() => _query = value),
                      decoration: const InputDecoration(
                        hintText: 'Find a title or author',
                        prefixIcon: Icon(Icons.search),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Wrap(
                      spacing: 8,
                      children: [
                        for (final (index, label) in [
                          'All',
                          'New',
                          'Reading',
                          'Finished',
                        ].indexed)
                          ChoiceChip(
                            label: Text(label),
                            selected: _filter == index,
                            onSelected: (_) => setState(() => _filter = index),
                          ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    if (visible.isEmpty)
                      const Padding(
                        padding: EdgeInsets.all(24),
                        child: Text(
                          'No books in this view. Try another filter.',
                        ),
                      ),
                    for (final book in visible)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 14),
                        child: LibraryBookCard(
                          book: book,
                          onOpen: () async {
                            if (widget.loadBooks == null) {
                              await LibraryService.markOpened(book);
                            }
                            if (!context.mounted) return;
                            await Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => ReaderScreen(book: book),
                              ),
                            );
                            await _reload();
                          },
                          onRemove: () => _confirmRemove(book),
                        ),
                      ),
                  ],
                ],
              ),
            ),
    );
  }
}
