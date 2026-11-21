part of 'flashcards_tab.dart';

class _FlashcardsView extends StatelessWidget {
  const _FlashcardsView({
    required this.words,
    required this.books,
    required this.mode,
    required this.sort,
    required this.loadWords,
    required this.loadBooks,
    required this.onOpenLibrary,
    required this.onModeChanged,
    required this.onSortChanged,
  });

  final List<CapturedWord>? words;
  final List<LibraryBook> books;
  final StudyMode mode;
  final SetSort sort;
  final Future<List<CapturedWord>> Function()? loadWords;
  final Future<List<LibraryBook>> Function()? loadBooks;
  final VoidCallback? onOpenLibrary;
  final ValueChanged<StudyMode> onModeChanged;
  final ValueChanged<SetSort> onSortChanged;

  LibraryBook? _bookFor(WordCollection collection) {
    final id = collection.id.split('|').first;
    for (final book in books) {
      if (book.id == id) return book;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final collections = WordCollection.group(words ?? [], sort: sort);
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          title: const Text('Learning'),
          actions: const [LanguageButton()],
          bottom: TabBar(
            onTap: (index) => onModeChanged(StudyMode.values[index]),
            padding: isEink(context)
                ? const EdgeInsets.symmetric(horizontal: 16)
                : null,
            indicatorPadding: isEink(context)
                ? const EdgeInsets.symmetric(horizontal: 6, vertical: 6)
                : EdgeInsets.zero,
            indicator: isEink(context)
                ? ShapeDecoration(
                    shape: RoundedRectangleBorder(
                      side: const BorderSide(color: Colors.black, width: 2),
                      borderRadius: BorderRadius.circular(10),
                    ),
                  )
                : null,
            indicatorSize: isEink(context)
                ? TabBarIndicatorSize.tab
                : TabBarIndicatorSize.label,
            labelColor: isEink(context) ? Colors.black : null,
            unselectedLabelColor: isEink(context) ? Colors.black : null,
            splashFactory: isEink(context) ? NoSplash.splashFactory : null,
            overlayColor: isEink(context)
                ? const WidgetStatePropertyAll(Colors.transparent)
                : null,
            tabs: const [
              Tab(text: 'Typing', icon: Icon(Icons.keyboard_alt_outlined)),
              Tab(text: 'Flashcards', icon: Icon(Icons.style_outlined)),
              Tab(text: 'Quiz', icon: Icon(Icons.fact_check_outlined)),
            ],
          ),
        ),
        body: words == null
            ? const Center(child: CircularProgressIndicator())
            : AdaptivePagedBody(
                gridTileWidth: 295,
                gridTileHeight: 260,
                padding: EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: isEink(context) ? 12 : 20,
                ),
                itemExtent: 136,
                pageKey: ValueKey('$mode/$sort'),
                header: [
                  LearningIntro(mode: mode),
                  SizedBox(height: isEink(context) ? 12 : 24),
                  if (collections.isEmpty && isTabletSurface(context))
                    CollectionWelcome(
                      title: 'Build your first set',
                      onOpenLibrary:
                          onOpenLibrary ??
                          () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) =>
                                  LibraryScreen(loadBooks: loadBooks),
                            ),
                          ),
                    )
                  else if (collections.isEmpty) ...[
                    const Text(
                      'Build your first set',
                      style: TextStyle(fontFamily: bookFont, fontSize: 25),
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      'Open a book and save a word. Each book becomes a collection; choose the size of its sets inside.',
                      style: TextStyle(color: slate, height: 1.5),
                    ),
                    const SizedBox(height: 20),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: FilledButton.icon(
                        onPressed:
                            onOpenLibrary ??
                            () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => const LibraryScreen(),
                              ),
                            ),
                        icon: const Icon(Icons.auto_stories_outlined),
                        label: const Text('Open library'),
                      ),
                    ),
                  ] else ...[
                    Row(
                      children: [
                        const Expanded(
                          child: Text(
                            'Your collections',
                            style: TextStyle(
                              fontFamily: bookFont,
                              fontSize: 25,
                            ),
                          ),
                        ),
                        IconButton(
                          tooltip: 'Your vocabulary',
                          icon: const Icon(Icons.edit_note),
                          onPressed: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) =>
                                  DictionaryTab(loadWords: loadWords),
                            ),
                          ),
                        ),
                      ],
                    ),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: ConstrainedBox(
                        constraints: BoxConstraints(
                          maxWidth: isTabletSurface(context)
                              ? 260
                              : double.infinity,
                        ),
                        child: DropdownButton<SetSort>(
                          value: sort,
                          isExpanded: true,
                          items: const [
                            DropdownMenuItem(
                              value: SetSort.due,
                              child: Text('Most words due'),
                            ),
                            DropdownMenuItem(
                              value: SetSort.recent,
                              child: Text('Recently added'),
                            ),
                            DropdownMenuItem(
                              value: SetSort.title,
                              child: Text('Book title · A–Z'),
                            ),
                          ],
                          onChanged: (value) => onSortChanged(value!),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                ],
                items: [
                  for (final collection in collections)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 16),
                      child: CollectionTile(
                        collection: collection,
                        mode: mode,
                        loadWords: loadWords,
                        book: _bookFor(collection),
                      ),
                    ),
                ],
              ),
      ),
    );
  }
}
