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
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: const Text('Learning'),
        actions: const [LanguageButton()],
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
                if (collections.isNotEmpty) ...[
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    children: [
                      for (final (choice, label) in [
                        (StudyMode.typing, 'Typing'),
                        (StudyMode.flashcards, 'Flashcards'),
                        (StudyMode.quiz, 'Quiz'),
                      ])
                        ChoiceChip(
                          label: Text(label),
                          selected: mode == choice,
                          onSelected: (_) => onModeChanged(choice),
                        ),
                    ],
                  ),
                  const SizedBox(height: 10),
                ],
                LearningIntro(
                  mode: mode,
                  onOpenLibrary: collections.isEmpty
                      ? onOpenLibrary ??
                            () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) =>
                                    LibraryScreen(loadBooks: loadBooks),
                              ),
                            )
                      : null,
                ),
                if (collections.isNotEmpty) ...[
                  SizedBox(height: isEink(context) ? 8 : 16),
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Your collections',
                          style: TextStyle(fontFamily: bookFont, fontSize: 25),
                        ),
                      ),
                      PopupMenuButton<SetSort>(
                        tooltip: 'Sort collections',
                        icon: const Icon(Icons.sort_rounded),
                        initialValue: sort,
                        onSelected: onSortChanged,
                        itemBuilder: (_) => [
                          for (final (value, label) in [
                            (SetSort.due, 'Most words due'),
                            (SetSort.recent, 'Recently added'),
                            (SetSort.title, 'Book title · A–Z'),
                          ])
                            CheckedPopupMenuItem(
                              value: value,
                              checked: value == sort,
                              child: Text(label),
                            ),
                        ],
                      ),
                      IconButton(
                        tooltip: 'Your vocabulary',
                        icon: const Icon(Icons.edit_note),
                        onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => DictionaryTab(loadWords: loadWords),
                          ),
                        ),
                      ),
                    ],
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
    );
  }
}
