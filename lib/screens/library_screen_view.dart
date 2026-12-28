part of 'library_screen.dart';

class _LibraryBrowser extends StatefulWidget {
  const _LibraryBrowser({
    required this.embedded,
    required this.books,
    required this.importing,
    required this.onImport,
    required this.onRefresh,
    required this.onOpen,
    required this.onRemove,
  });

  final bool embedded;
  final List<LibraryBook>? books;
  final bool importing;
  final Future<void> Function() onImport;
  final Future<void> Function() onRefresh;
  final ValueChanged<LibraryBook> onOpen;
  final ValueChanged<LibraryBook> onRemove;

  @override
  State<_LibraryBrowser> createState() => _LibraryBrowserState();
}

int _readingStatus(LibraryBook book) {
  if (book.percentRead >= 100) return 3;
  if (book.lastOpenedAt != null || book.percentRead > 0) return 2;
  return 1;
}

class _LibraryBrowserState extends State<_LibraryBrowser> {
  String _query = '';
  int _filter = 0;

  bool _shows(LibraryBook book) {
    final text = '${book.title} ${book.author}'.toLowerCase();
    if (!text.contains(_query.trim().toLowerCase())) return false;
    return _filter == 0 || _filter == _readingStatus(book);
  }

  @override
  Widget build(BuildContext context) {
    final books = widget.books;
    return Scaffold(
      backgroundColor: widget.embedded ? Colors.transparent : null,
      appBar: widget.embedded ? null : AppBar(title: const Text('Library')),
      body: books == null
          ? const Center(child: CircularProgressIndicator())
          : _shelf(context, books),
    );
  }

  Widget _shelf(BuildContext context, List<LibraryBook> books) {
    final paper = isEink(context);
    final visible = LibraryService.byRecentlyRead(books).where(_shows).toList();
    return AdaptivePagedBody(
      gridTileWidth: 215,
      gridTileHeight: 334,
      onRefresh: widget.onRefresh,
      padding: pagePadding(context)
          .copyWith(top: widget.embedded ? 0 : 8, bottom: paper ? 8 : 24),
      itemExtent: LibraryBookCard.einkExtent,
      joined: !isTabletSurface(context),
      pageKey: ValueKey('$_query/$_filter'),
      header: _header(context, books, visible.length),
      items: [for (final book in visible) _bookTile(context, book)],
    );
  }

  List<Widget> _header(
    BuildContext context,
    List<LibraryBook> books,
    int visibleCount,
  ) {
    final paper = isEink(context);
    return [
      EditorialMasthead(
        title: 'Your reading shelf',
        subtitle: books.isEmpty
            ? 'Add your first book to start reading.'
            : counted(books.length, 'book'),
        action: FilledButton(
          onPressed: widget.importing ? null : widget.onImport,
          child: Text(widget.importing ? 'Loading…' : 'Add EPUB'),
        ),
      ),
      if (books.isNotEmpty) ...[
        SizedBox(height: paper ? 8 : 16),
        _LibraryControls(
          selectedFilter: _filter,
          onQueryChanged: (value) => setState(() => _query = value),
          onFilterChanged: (value) => setState(() => _filter = value),
        ),
      ],
      SizedBox(height: paper ? 8 : 16),
      if (books.isNotEmpty && visibleCount == 0)
        const Padding(
          padding: EdgeInsets.symmetric(vertical: 16),
          child: Text('No books in this view. Try another filter.'),
        ),
    ];
  }

  Widget _bookTile(BuildContext context, LibraryBook book) =>
      isTabletSurface(context)
      ? Padding(
          padding: const EdgeInsets.only(bottom: 14),
          child: ShelfBookCard(
            book: book,
            onOpen: () => widget.onOpen(book),
            onRemove: () => widget.onRemove(book),
          ),
        )
      : LibraryBookCard(
          book: book,
          onOpen: () => widget.onOpen(book),
          onRemove: () => widget.onRemove(book),
        );
}

class _LibraryControls extends StatelessWidget {
  const _LibraryControls({
    required this.selectedFilter,
    required this.onQueryChanged,
    required this.onFilterChanged,
  });

  final int selectedFilter;
  final ValueChanged<String> onQueryChanged;
  final ValueChanged<int> onFilterChanged;

  @override
  Widget build(BuildContext context) {
    final chips = [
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
    ];
    final filters = LayoutBuilder(
      builder: (context, constraints) =>
          isCompactEink(context) && constraints.hasBoundedWidth
          ? Row(
              spacing: 8,
              children: [for (final chip in chips) Expanded(child: chip)],
            )
          : Wrap(spacing: 8, runSpacing: 8, children: chips),
    );
    return CatalogSearch(
      hint: 'Find a title or author',
      onQueryChanged: onQueryChanged,
      filters: filters,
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
    final fill = paper ? Colors.black : sage;
    final text = paper ? Colors.white : coral;
    return MergeSemantics(
      child: Semantics(
        selected: selected,
        child: OutlinedButton(
          onPressed: onTap,
          style: OutlinedButton.styleFrom(
            minimumSize: Size(0, paper ? 48 : 44),
            padding: const EdgeInsets.symmetric(horizontal: 12),
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            backgroundColor: selected
                ? fill
                : paper
                ? Colors.white
                : glassFill,
            foregroundColor: selected ? text : paperInk(context, ink),
            side: BorderSide(
              color: selected ? fill : paperInk(context, controlBorder),
            ),
            textStyle: labelStyle(context).copyWith(fontSize: 14),
          ),
          child: Text(label),
        ),
      ),
    );
  }
}
