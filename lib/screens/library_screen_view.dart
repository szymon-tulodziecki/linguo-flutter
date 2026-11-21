part of 'library_screen.dart';

class _LibraryBrowser extends StatefulWidget {
  const _LibraryBrowser({
    required this.books,
    required this.importing,
    required this.onImport,
    required this.onRefresh,
    required this.onOpen,
    required this.onRemove,
  });

  final List<LibraryBook>? books;
  final bool importing;
  final Future<void> Function() onImport;
  final Future<void> Function() onRefresh;
  final ValueChanged<LibraryBook> onOpen;
  final ValueChanged<LibraryBook> onRemove;

  @override
  State<_LibraryBrowser> createState() => _LibraryBrowserState();
}

class _LibraryBrowserState extends State<_LibraryBrowser> {
  String _query = '';
  int _filter = 0;

  @override
  Widget build(BuildContext context) {
    final tablet = isTabletSurface(context);
    final books = widget.books;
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
      appBar: AppBar(
        title: const Text('Library'),
        actions: [
          if (tablet)
            Padding(
              padding: const EdgeInsets.only(right: 20),
              child: FilledButton.icon(
                onPressed: widget.importing ? null : widget.onImport,
                icon: const Icon(Icons.add, size: 20),
                label: Text(widget.importing ? 'Loading…' : 'Add EPUB'),
              ),
            ),
          if (isEink(context))
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: TextButton.icon(
                onPressed: widget.importing ? null : widget.onImport,
                style: TextButton.styleFrom(
                  minimumSize: const Size(0, 40),
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  side: const BorderSide(color: Colors.black),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                icon: const Icon(Icons.add, size: 20),
                label: Text(widget.importing ? 'Loading…' : 'Add EPUB'),
              ),
            ),
        ],
      ),
      floatingActionButton: isEink(context) || tablet
          ? null
          : FloatingActionButton.extended(
              onPressed: widget.importing ? null : widget.onImport,
              icon: widget.importing
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.add),
              label: Text(widget.importing ? 'Loading…' : 'Add EPUB'),
            ),
      body: books == null
          ? const Center(child: CircularProgressIndicator())
          : AdaptivePagedBody(
              gridTileWidth: 215,
              gridTileHeight: 334,
              onRefresh: widget.onRefresh,
              padding: EdgeInsets.fromLTRB(
                20,
                8,
                20,
                isEink(context)
                    ? 8
                    : tablet
                    ? 24
                    : 110,
              ),
              itemExtent: isEink(context) ? 112 : roomy(context, 144.0, 190.0),
              pageKey: ValueKey('$_query/$_filter'),
              header: [
                if (tablet) ...[
                  const EditorialMasthead(
                    title: 'A place for every chapter.',
                    subtitle: 'Your books, ready when you are.',
                  ),
                  const SizedBox(height: 20),
                ] else if (!isEink(context)) ...[
                  ClipRRect(
                    borderRadius: BorderRadius.circular(18),
                    child: SizedBox(
                      height: roomy(context, 150.0, 200.0),
                      width: double.infinity,
                      child: Image.asset(
                        'assets/illustrations/library-philosopher.png',
                        fit: BoxFit.cover,
                        semanticLabel:
                            'A philosopher reading on a sunlit terrace',
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
                if (books.isEmpty) ...[
                  const Text(
                    'Your shelf is empty',
                    style: TextStyle(fontFamily: bookFont, fontSize: 25),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Add an EPUB to start reading and collecting words.',
                    style: TextStyle(
                      color: paperInk(context, slate),
                      height: 1.5,
                    ),
                  ),
                ] else ...[
                  TextField(
                    onChanged: (value) => setState(() => _query = value),
                    decoration: const InputDecoration(
                      hintText: 'Find a title or author',
                      prefixIcon: Icon(Icons.search),
                    ),
                  ),
                  const SizedBox(height: 4),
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
                  const SizedBox(height: 8),
                  if (visible.isEmpty)
                    const Padding(
                      padding: EdgeInsets.all(24),
                      child: Text('No books in this view. Try another filter.'),
                    ),
                ],
              ],
              items: [
                for (final book in visible)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 14),
                    child: tablet
                        ? ShelfBookCard(
                            book: book,
                            onOpen: () => widget.onOpen(book),
                            onRemove: () => widget.onRemove(book),
                          )
                        : LibraryBookCard(
                            book: book,
                            onOpen: () => widget.onOpen(book),
                            onRemove: () => widget.onRemove(book),
                          ),
                  ),
              ],
            ),
    );
  }
}
