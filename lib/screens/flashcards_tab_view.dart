part of 'flashcards_tab.dart';

class _StudySetPicker extends StatefulWidget {
  const _StudySetPicker({
    required this.mode,
    required this.loadWords,
    required this.loadBooks,
    required this.onOpenLibrary,
  });

  final StudyMode mode;
  final Future<List<LibraryBook>> Function() loadBooks;
  final Future<List<CapturedWord>> Function() loadWords;
  final VoidCallback onOpenLibrary;

  @override
  State<_StudySetPicker> createState() => _StudySetPickerState();
}

class _StudySetPickerState extends State<_StudySetPicker> {
  late final Study _study = StudyScope.of(context);
  late Future<List<CapturedWord>> _words;
  Future<List<LibraryBook>>? _books;
  final _search = TextEditingController();
  final _toggled = <String>{};

  void _searchChanged(String _) => setState(_toggled.clear);

  void _refreshBooks() => setState(() => _books = null);

  @override
  void initState() {
    super.initState();
    _words = widget.loadWords();
    _study.words.revision.addListener(_reload);
    LibraryService.revision.addListener(_refreshBooks);
  }

  void _reload() => setState(() {
    _words = widget.loadWords();
  });

  @override
  void dispose() {
    _study.words.revision.removeListener(_reload);
    LibraryService.revision.removeListener(_refreshBooks);
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(widget.mode.label)),
    body: FutureBuilder<List<CapturedWord>>(
      future: _words,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(
            child: TextButton(
              onPressed: _reload,
              child: const Text('Retry loading sets'),
            ),
          );
        }
        final words = snapshot.data;
        if (words == null) {
          return const Center(child: CircularProgressIndicator());
        }
        if (words.isEmpty) return _noWords();
        return FutureBuilder<List<LibraryBook>>(
          future: _books ??= widget.loadBooks(),
          builder: (context, books) => ListenableBuilder(
            listenable: _study.preferences,
            builder: (context, _) =>
                _catalog(context, words, books.data ?? const <LibraryBook>[]),
          ),
        );
      },
    ),
  );

  Widget _noWords() => SingleChildScrollView(
    padding: const EdgeInsets.all(20),
    child: CollectionWelcome(
      title: 'Nothing to practise yet.',
      message: 'Save words from a book to start practising.',
      onOpenLibrary: widget.onOpenLibrary,
    ),
  );

  void _toggle(BuildContext context, String id) {
    FocusScope.of(context).unfocus();
    setState(() {
      if (!_toggled.remove(id)) _toggled.add(id);
    });
  }

  Widget _catalog(
    BuildContext context,
    List<CapturedWord> words,
    List<LibraryBook> library,
  ) {
    final query = _search.text;
    final entries = buildCatalog(
      words,
      sort: SetSort.recent,
      optionsFor: _study.preferences.collection,
      query: query,
      books: library,
      searchWords: true,
    );
    final path = _study.preferences.path(words);
    final now = DateTime.now();
    final session = query.isEmpty && widget.mode.schedules
        ? StudyPlan.next(path, now: now)?.unanswered(now)
        : null;
    final offered = session != null && session.words.isNotEmpty;
    final rows = setCatalogRows(
      entries: entries,
      isExpanded: (entry) => entry.isExpanded(query, _toggled),
      showOptions: false,
      books: library,
      onToggle: (id) => _toggle(context, id),
      setRow: (entry, set) =>
          _setRow(context, widget.mode, set.title, entry.wordsIn(set)),
    );
    return AdaptivePagedBody(
      header: [
        if (offered) ...[
          _ScheduledSession(mode: widget.mode, path: path, session: session),
          const SizedBox(height: 12),
        ],
        CatalogSearch(
          label: offered ? 'All sets' : 'Sets',
          hint: 'Search books or sets',
          resultCount: matchingSetCount(entries),
          controller: _search,
          onQueryChanged: _searchChanged,
        ),
        const SizedBox(height: 12),
        if (rows.isEmpty) const Text('No matching books or sets.'),
      ],
      pageKey: ValueKey(query),
      itemExtent: setCatalogRowExtent,
      joined: true,
      items: rows,
    );
  }
}
