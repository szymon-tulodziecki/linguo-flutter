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
  late Future<List<CapturedWord>> _words;
  Future<List<LibraryBook>>? _books;
  final _search = TextEditingController();
  final _expanded = <String>{};
  final _collapsedMatches = <String>{};

  void _searchChanged(String _) => setState(_collapsedMatches.clear);

  void _refreshBooks() => setState(() => _books = null);

  @override
  void initState() {
    super.initState();
    _words = widget.loadWords();
    WordService.revision.addListener(_reload);
    LibraryService.revision.addListener(_refreshBooks);
  }

  void _reload() => setState(() => _words = widget.loadWords());

  @override
  void dispose() {
    WordService.revision.removeListener(_reload);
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
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final collections = WordCollection.group(snapshot.data!);
        final catalog = <String, List<WordCollection>>{};
        for (final collection in collections) {
          final word = collection.words.first;
          final key = word.bookId == null
              ? 'title:${word.bookTitle ?? ''}'
              : 'id:${word.bookId}';
          catalog.putIfAbsent(key, () => []).add(collection);
        }
        if (collections.isEmpty) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'Save words from a book to start practising.',
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 12),
                  FilledButton(
                    onPressed: widget.onOpenLibrary,
                    child: const Text('Open library'),
                  ),
                ],
              ),
            ),
          );
        }
        return FutureBuilder<List<LibraryBook>>(
          future: _books ??= widget.loadBooks(),
          builder: (context, books) => ListenableBuilder(
            listenable: studyPreferences,
            builder: (context, _) {
              final query = _search.text.trim().toLowerCase();
              final rows = <Widget>[];
              var matchingSets = 0;
              for (final entry in catalog.entries) {
                final groups = entry.value;
                final book = _sourceBook(
                  groups.first.words.first,
                  books.data ?? const [],
                );
                final title = book?.title ?? groups.first.title;
                final matchesBook = title.toLowerCase().contains(query);
                final expanded = query.isEmpty
                    ? _expanded.contains(entry.key)
                    : !_collapsedMatches.contains(entry.key);
                final sets = [
                  for (final group in groups)
                    for (final (name, words) in _studySets(group))
                      if (matchesBook ||
                          name.toLowerCase().contains(query) ||
                          words.any(
                            (word) =>
                                word.word.contains(query) ||
                                (word.translation?.toLowerCase().contains(
                                      query,
                                    ) ??
                                    false),
                          ))
                        (group, name, words),
                ];
                if (sets.isEmpty) continue;
                matchingSets += sets.length;
                rows.add(
                  _bookTile(context, title, book, sets.length, expanded, () {
                    FocusScope.of(context).unfocus();
                    setState(() {
                      final toggled = query.isEmpty
                          ? _expanded
                          : _collapsedMatches;
                      if (!toggled.remove(entry.key)) toggled.add(entry.key);
                    });
                  }),
                );
                if (expanded) {
                  for (final (group, name, words) in sets) {
                    rows.add(_setRow(context, widget.mode, group, name, words));
                  }
                }
              }
              return AdaptivePagedBody(
                header: [
                  CatalogSearch(
                    label: 'SETS',
                    hint: 'Search books or sets',
                    resultCount: matchingSets,
                    controller: _search,
                    onQueryChanged: _searchChanged,
                  ),
                  const SizedBox(height: 12),
                  if (rows.isEmpty) const Text('No matching books or sets.'),
                ],
                pageKey: ValueKey(query),
                itemExtent: 140,
                items: rows,
              );
            },
          ),
        );
      },
    ),
  );
}

Iterable<(String, List<CapturedWord>)> _studySets(
  WordCollection collection,
) sync* {
  final options = studyPreferences.collection(collection.id);
  final batches = collection.batchesOf(options.size);
  final byId = {for (final word in collection.words) word.identity: word};
  for (final (index, words) in batches.indexed) {
    yield ('Set ${index + 1}', words);
  }
  for (final copy in options.copies) {
    yield (
      copy.title,
      copy.words.map((id) => byId[id]).whereType<CapturedWord>().toList(),
    );
  }
}
