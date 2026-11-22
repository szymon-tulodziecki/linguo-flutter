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
          if (tablet && (books?.isNotEmpty ?? false))
            Padding(
              padding: const EdgeInsets.only(right: 20),
              child: FilledButton.icon(
                onPressed: widget.importing ? null : widget.onImport,
                icon: const Icon(Icons.add, size: 20),
                label: Text(widget.importing ? 'Loading…' : 'Add EPUB'),
              ),
            ),
          if (isEink(context) && (books?.isNotEmpty ?? false))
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
      floatingActionButton:
          isEink(context) || tablet || !(books?.isNotEmpty ?? false)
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
                _LibraryOverview(
                  books: books,
                  resultCount: visible.length,
                  tablet: tablet,
                  importing: widget.importing,
                  selectedFilter: _filter,
                  onImport: widget.onImport,
                  onQueryChanged: (value) => setState(() => _query = value),
                  onFilterChanged: (value) => setState(() => _filter = value),
                ),
                SizedBox(height: isEink(context) ? 6 : 12),
                if (visible.isEmpty && books.isNotEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 16),
                    child: Text('No books in this view. Try another filter.'),
                  ),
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

class _LibraryOverview extends StatelessWidget {
  const _LibraryOverview({
    required this.books,
    required this.resultCount,
    required this.tablet,
    required this.importing,
    required this.selectedFilter,
    required this.onImport,
    required this.onQueryChanged,
    required this.onFilterChanged,
  });

  final List<LibraryBook> books;
  final int resultCount;
  final bool tablet;
  final bool importing;
  final int selectedFilter;
  final VoidCallback onImport;
  final ValueChanged<String> onQueryChanged;
  final ValueChanged<int> onFilterChanged;

  @override
  Widget build(BuildContext context) {
    final hero = EditorialMasthead(
      title: 'Your reading shelf.',
      subtitle: books.isEmpty
          ? 'Add your first EPUB.'
          : '${books.length} ${books.length == 1 ? 'book' : 'books'} ready to read.',
    );
    if (books.isEmpty) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          hero,
          SizedBox(height: isEink(context) ? 8 : 18),
          _EmptyShelf(importing: importing, onImport: onImport),
        ],
      );
    }
    final controls = _LibraryControls(
      resultCount: resultCount,
      selectedFilter: selectedFilter,
      onQueryChanged: onQueryChanged,
      onFilterChanged: onFilterChanged,
    );
    if (tablet) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(flex: 6, child: hero),
          const SizedBox(width: 14),
          Expanded(flex: 5, child: controls),
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        hero,
        SizedBox(height: isEink(context) ? 8 : 18),
        controls,
      ],
    );
  }
}

class _LibraryControls extends StatelessWidget {
  const _LibraryControls({
    required this.resultCount,
    required this.selectedFilter,
    required this.onQueryChanged,
    required this.onFilterChanged,
  });

  final int resultCount;
  final int selectedFilter;
  final ValueChanged<String> onQueryChanged;
  final ValueChanged<int> onFilterChanged;

  @override
  Widget build(BuildContext context) {
    final paper = isEink(context);
    return Material(
      color: paper ? Colors.white : glassFill,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(paper ? 12 : 18),
        side: BorderSide(color: paper ? Colors.black : rule),
      ),
      child: Padding(
        padding: EdgeInsets.all(paper ? 8 : 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Text(
                  'SHELF',
                  style: TextStyle(
                    fontFamily: 'IBMPlexMono',
                    fontSize: 9,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.5,
                    color: paperInk(context, coral),
                  ),
                ),
                const Spacer(),
                Text(
                  '$resultCount shown',
                  style: TextStyle(
                    fontFamily: 'IBMPlexMono',
                    fontSize: 10,
                    color: paperInk(context, slate),
                  ),
                ),
              ],
            ),
            SizedBox(height: paper ? 6 : 10),
            TextField(
              onChanged: onQueryChanged,
              decoration: InputDecoration(
                hintText: 'Find a title or author',
                prefixIcon: const Icon(Icons.search),
                isDense: paper,
              ),
            ),
            SizedBox(height: paper ? 7 : 10),
            Wrap(
              spacing: 7,
              runSpacing: 7,
              children: [
                for (final (index, label) in [
                  'All',
                  'New',
                  'Reading',
                  'Finished',
                ].indexed)
                  _ShelfFilter(
                    label: label,
                    selected: selectedFilter == index,
                    onTap: () => onFilterChanged(index),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ShelfFilter extends StatelessWidget {
  const _ShelfFilter({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final paper = isEink(context);
    return Material(
      color: selected
          ? paper
                ? Colors.black
                : const Color(0xFFE7EDE4)
          : Colors.transparent,
      shape: StadiumBorder(
        side: BorderSide(
          color: paper
              ? Colors.black
              : selected
              ? coral
              : rule,
        ),
      ),
      child: InkWell(
        onTap: onTap,
        customBorder: const StadiumBorder(),
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: paper ? 10 : 13,
            vertical: paper ? 6 : 8,
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: paper ? 12 : 13,
              fontWeight: FontWeight.w700,
              color: selected && paper ? Colors.white : paperInk(context, ink),
            ),
          ),
        ),
      ),
    );
  }
}

class _EmptyShelf extends StatelessWidget {
  const _EmptyShelf({required this.importing, required this.onImport});

  final bool importing;
  final VoidCallback onImport;

  @override
  Widget build(BuildContext context) => Material(
    color: isEink(context) ? Colors.white : glassFill,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(16),
      side: BorderSide(color: isEink(context) ? Colors.black : rule),
    ),
    child: Padding(
      padding: EdgeInsets.all(isEink(context) ? 10 : 18),
      child: Row(
        children: [
          const _ShelfMark(),
          const SizedBox(width: 12),
          const Expanded(child: Text('EPUB files stay on this device.')),
          const SizedBox(width: 12),
          FilledButton(
            onPressed: importing ? null : onImport,
            child: Text(importing ? 'Loading…' : 'Add EPUB'),
          ),
        ],
      ),
    ),
  );
}

class _ShelfMark extends StatelessWidget {
  const _ShelfMark();

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Bookshelf',
    child: Container(
      key: const Key('empty-shelf-mark'),
      width: 44,
      height: 44,
      decoration: BoxDecoration(
        color: isEink(context) ? Colors.white : const Color(0xFFE7EDE4),
        borderRadius: BorderRadius.circular(11),
        border: Border.all(color: isEink(context) ? Colors.black : rule),
      ),
      child: CustomPaint(painter: _ShelfMarkPainter(isEink(context))),
    ),
  );
}

class _ShelfMarkPainter extends CustomPainter {
  const _ShelfMarkPainter(this.paper);

  final bool paper;

  @override
  void paint(Canvas canvas, Size size) {
    final outline = Paint()
      ..color = Colors.black
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.7;
    final shelf = Paint()
      ..color = paper ? Colors.black : coral
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round;
    final books = [
      (const Rect.fromLTWH(9, 13, 7, 19), coral),
      (const Rect.fromLTWH(17.5, 9, 8, 23), teal),
      (const Rect.fromLTWH(27, 15, 7, 17), sun),
    ];
    for (final (rect, colour) in books) {
      final shape = RRect.fromRectAndRadius(rect, const Radius.circular(1.5));
      canvas.drawRRect(shape, Paint()..color = paper ? Colors.white : colour);
      canvas.drawRRect(shape, outline);
      canvas.drawLine(
        Offset(rect.left + 1.5, rect.top + 4),
        Offset(rect.right - 1.5, rect.top + 4),
        outline,
      );
    }
    canvas.drawLine(const Offset(7, 34), const Offset(37, 34), shelf);
    canvas.drawLine(const Offset(10, 37), const Offset(34, 37), shelf);
  }

  @override
  bool shouldRepaint(covariant _ShelfMarkPainter oldDelegate) =>
      oldDelegate.paper != paper;
}
