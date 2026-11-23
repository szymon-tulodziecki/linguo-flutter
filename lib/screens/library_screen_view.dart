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
                if (books.isEmpty)
                  const _EmptyLibraryArt()
                else if (visible.isEmpty)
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
      child: LayoutBuilder(
        builder: (context, constraints) {
          final stacked = constraints.maxWidth < 380;
          final action = FilledButton(
            onPressed: importing ? null : onImport,
            child: Text(importing ? 'Loading…' : 'Add EPUB'),
          );
          if (stacked) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text('EPUB files stay on this device.'),
                const SizedBox(height: 12),
                action,
              ],
            );
          }
          return Row(
            children: [
              const Expanded(child: Text('EPUB files stay on this device.')),
              const SizedBox(width: 12),
              action,
            ],
          );
        },
      ),
    ),
  );
}

class _EmptyLibraryArt extends StatelessWidget {
  const _EmptyLibraryArt();

  @override
  Widget build(BuildContext context) {
    final paper = isEink(context);
    final compact = MediaQuery.sizeOf(context).width < 480;
    return Padding(
      padding: EdgeInsets.fromLTRB(0, paper ? 12 : 22, 0, paper ? 8 : 18),
      child: Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: paper ? 430 : 620),
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(paper ? 3 : 8),
              boxShadow: paper
                  ? null
                  : const [
                      BoxShadow(
                        color: Color(0x24263C34),
                        blurRadius: 18,
                        offset: Offset(0, 7),
                      ),
                    ],
            ),
            child: AspectRatio(
              aspectRatio: 1.5,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(paper ? 3 : 8),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    if (paper)
                      ColoredBox(
                        color: Colors.white,
                        child: SvgPicture.asset(
                          'assets/illustrations/empty-library-theatre-eink.svg',
                          key: const Key('empty-library-art'),
                          fit: BoxFit.cover,
                          semanticsLabel: 'An empty ancient Greek theatre',
                        ),
                      )
                    else
                      Image.asset(
                        'assets/illustrations/empty-library-theatre.webp',
                        key: const Key('empty-library-art'),
                        fit: BoxFit.cover,
                        semanticLabel: 'An empty ancient Greek theatre',
                      ),
                    IgnorePointer(
                      child: SvgPicture.asset(
                        'assets/illustrations/empty-library-frame.svg',
                        key: const Key('empty-library-frame'),
                        fit: BoxFit.fill,
                        colorFilter: paper
                            ? const ColorFilter.mode(
                                Colors.black,
                                BlendMode.srcIn,
                              )
                            : null,
                      ),
                    ),
                    Align(
                      alignment: Alignment.bottomCenter,
                      child: Padding(
                        padding: EdgeInsets.fromLTRB(
                          paper ? 24 : 34,
                          0,
                          paper ? 24 : 34,
                          paper ? 15 : 20,
                        ),
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: paper
                                ? Colors.white
                                : cream.withValues(alpha: 0.94),
                            border: Border.all(
                              color: paper ? Colors.black : coral,
                            ),
                            borderRadius: BorderRadius.circular(paper ? 1 : 4),
                          ),
                          child: Padding(
                            padding: EdgeInsets.symmetric(
                              horizontal: paper ? 9 : 14,
                              vertical: paper ? 5 : 7,
                            ),
                            child: Text(
                              compact ? 'The stage is waiting.' : 'A library without books is a stage without actors.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontFamily: 'Literata',
                                fontSize: paper ? 11 : 13,
                                fontWeight: FontWeight.w700,
                                color: paperInk(context, ink),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
