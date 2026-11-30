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
                rows.add(
                  _bookTile(
                    context,
                    entry.key,
                    title,
                    book,
                    sets.length,
                    expanded,
                    query.isNotEmpty,
                  ),
                );
                if (expanded) {
                  for (final (group, name, words) in sets) {
                    rows.add(_setRow(context, group, name, words));
                  }
                }
              }
              return AdaptivePagedBody(
                header: [
                  TextField(
                    controller: _search,
                    onChanged: _searchChanged,
                    decoration: InputDecoration(
                      hintText: 'Search books or sets',
                      prefixIcon: const Icon(Icons.search),
                      suffixIcon: _search.text.isEmpty
                          ? null
                          : IconButton(
                              tooltip: 'Clear search',
                              icon: const Icon(Icons.close),
                              onPressed: () {
                                _search.clear();
                                _searchChanged('');
                              },
                            ),
                    ),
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

  Widget _bookTile(
    BuildContext context,
    String key,
    String title,
    LibraryBook? book,
    int count,
    bool expanded,
    bool searching,
  ) {
    return Semantics(
      button: true,
      expanded: expanded,
      child: Padding(
        padding: EdgeInsets.only(bottom: expanded ? 4 : 10),
        child: Material(
          color: isEink(context) ? Colors.white : glassFill,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: BorderSide(color: paperInk(context, rule)),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () {
              FocusScope.of(context).unfocus();
              setState(() {
                final toggled = searching ? _collapsedMatches : _expanded;
                if (!toggled.remove(key)) toggled.add(key);
              });
            },
            child: Padding(
              padding: const EdgeInsets.all(10),
              child: Row(
                children: [
                  CollectionCover(
                    title: title,
                    book: book,
                    width: 68,
                    height: 102,
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontFamily: bookFont,
                            fontSize: 20,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text('$count ${count == 1 ? 'set' : 'sets'}'),
                      ],
                    ),
                  ),
                  Icon(expanded ? Icons.expand_less : Icons.expand_more),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _setRow(
    BuildContext context,
    WordCollection collection,
    String title,
    List<CapturedWord> words,
  ) {
    final language = collection.words.first;
    final ready = words.where((word) => word.hasTranslation).toList();
    final needsChoices =
        widget.mode == StudyMode.quiz &&
        ready.map((word) => word.translation!.trim()).toSet().length < 2;
    final enabled = ready.isNotEmpty && !needsChoices;
    final status = ready.isEmpty
        ? 'Needs a translation'
        : needsChoices
        ? 'Needs two different translations'
        : '${ready.length} ${ready.length == 1 ? 'word' : 'words'}';
    return Padding(
      padding: const EdgeInsetsDirectional.only(start: 20),
      child: DecoratedBox(
        decoration: BoxDecoration(
          border: BorderDirectional(
            start: BorderSide(color: paperInk(context, rule), width: 2),
          ),
        ),
        child: ListTile(
          leading: const Icon(Icons.style_outlined),
          enabled: enabled,
          title: Text(title),
          subtitle: Text(
            '${language.sourceLanguage.toUpperCase()} → ${language.targetLanguage.toUpperCase()}\n$status',
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
          ),
          trailing: enabled ? const Icon(Icons.play_arrow_outlined) : null,
          onTap: enabled
              ? () => launchStudy(context, ready, widget.mode, title: title)
              : null,
        ),
      ),
    );
  }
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
