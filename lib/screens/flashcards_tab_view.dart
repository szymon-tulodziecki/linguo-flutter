part of 'flashcards_tab.dart';

class _StudySetPicker extends StatefulWidget {
  const _StudySetPicker({
    required this.mode,
    required this.loadWords,
    required this.loadBooks,
    this.bookKey,
    this.bookTitle,
    required this.onOpenLibrary,
  });

  final StudyMode mode;
  final Future<List<LibraryBook>> Function() loadBooks;
  final String? bookKey, bookTitle;
  final Future<List<CapturedWord>> Function() loadWords;
  final VoidCallback onOpenLibrary;

  @override
  State<_StudySetPicker> createState() => _StudySetPickerState();
}

class _StudySetPickerState extends State<_StudySetPicker> {
  late Future<List<CapturedWord>> _words;
  Future<List<LibraryBook>>? _books;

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
        if (widget.bookKey != null) {
          final selected = catalog[widget.bookKey] ?? [];
          return ListenableBuilder(
            listenable: studyPreferences,
            builder: (context, _) => AdaptivePagedBody(
              header: [
                _pickerHeading(context, widget.bookTitle!),
                const SizedBox(height: 8),
              ],
              itemExtent: 92,
              items: [
                if (selected.isEmpty) const Text('No sets left in this book.'),
                for (final collection in selected)
                  ..._setRows(context, collection),
              ],
            ),
          );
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
          builder: (context, books) => AdaptivePagedBody(
            header: [
              _pickerHeading(context, 'Choose a book'),
              const SizedBox(height: 12),
            ],
            gridTileWidth: 310,
            gridTileHeight: 140,
            itemExtent: 140,
            items: [
              for (final entry in catalog.entries)
                _bookTile(
                  context,
                  entry.key,
                  entry.value,
                  books.data ?? const [],
                ),
            ],
          ),
        );
      },
    ),
  );

  Widget _pickerHeading(BuildContext context, String title) => Text(
    title,
    style: TextStyle(
      fontFamily: bookFont,
      fontSize: 24,
      color: paperInk(context, ink),
    ),
  );

  Widget _bookTile(
    BuildContext context,
    String key,
    List<WordCollection> collections,
    List<LibraryBook> books,
  ) {
    final source = collections.first.words.first;
    final book = _sourceBook(source, books);
    final title = book?.title ?? collections.first.title;
    final count = collections.fold(0, (sum, c) => sum + c.words.length);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: isEink(context) ? Colors.white : glassFill,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: paperInk(context, rule)),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => _StudySetPicker(
                mode: widget.mode,
                loadWords: widget.loadWords,
                loadBooks: widget.loadBooks,
                onOpenLibrary: widget.onOpenLibrary,
                bookKey: key,
                bookTitle: title,
              ),
            ),
          ),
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
                      Text('$count ${count == 1 ? 'word' : 'words'}'),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Iterable<Widget> _setRows(
    BuildContext context,
    WordCollection collection,
  ) sync* {
    final language = collection.words.first;
    for (final (title, words) in _studySets(collection)) {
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
      yield ListTile(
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
      );
    }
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
