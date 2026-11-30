part of 'flashcards_tab.dart';

class _RecentStudySets extends StatefulWidget {
  const _RecentStudySets({
    required this.load,
    required this.loadBooks,
    required this.onOpenLibrary,
  });
  final Future<List<CapturedWord>> Function() load;
  final Future<List<LibraryBook>> Function() loadBooks;
  final VoidCallback onOpenLibrary;

  @override
  State<_RecentStudySets> createState() => _RecentStudySetsState();
}

class _RecentStudySetsState extends State<_RecentStudySets> {
  late Future<List<CapturedWord>> _words;
  Future<List<LibraryBook>>? _books;

  void _refreshCovers() => setState(() => _books = null);

  @override
  void initState() {
    super.initState();
    _words = widget.load();
    WordService.revision.addListener(_reload);
    LibraryService.revision.addListener(_refreshCovers);
  }

  void _reload() => setState(() => _words = widget.load());

  @override
  void dispose() {
    WordService.revision.removeListener(_reload);
    LibraryService.revision.removeListener(_refreshCovers);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<List<CapturedWord>>(
    future: _words,
    builder: (context, snapshot) {
      if (snapshot.hasError) {
        return TextButton(
          onPressed: _reload,
          child: const Text('Reload recent sets'),
        );
      }
      if (!snapshot.hasData) return const SizedBox.shrink();
      final words = snapshot.requireData;
      if (words.isEmpty) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Save a word while reading to build your first practice set.',
            ),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: widget.onOpenLibrary,
              child: const Text('Open library'),
            ),
          ],
        );
      }
      return ListenableBuilder(
        listenable: studyPreferences,
        builder: (context, _) {
          final sets = _recentSets(words);
          if (sets.isEmpty) {
            return const Text(
              'Add translations in Sets to practise your saved words.',
            );
          }
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Recent sets',
                style: TextStyle(
                  fontFamily: bookFont,
                  fontSize: 22,
                  color: paperInk(context, ink),
                ),
              ),
              const SizedBox(height: 8),
              FutureBuilder<List<LibraryBook>>(
                future: _books ??= widget.loadBooks(),
                builder: (context, snapshot) {
                  final books = snapshot.data ?? const <LibraryBook>[];
                  return LayoutBuilder(
                    builder: (context, constraints) {
                      final width = constraints.maxWidth;
                      final columns = (width / 240).floor().clamp(
                        1,
                        sets.length,
                      );
                      final tileWidth = (width - (columns - 1) * 8) / columns;
                      if (width >= 480 && sets.length > columns) {
                        return SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children: [
                              for (final set in sets) ...[
                                if (set != sets.first) const SizedBox(width: 8),
                                SizedBox(
                                  width: tileWidth - 12,
                                  child: _recentSetButton(context, set, books),
                                ),
                              ],
                            ],
                          ),
                        );
                      }
                      return Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        children: [
                          for (final set in sets)
                            SizedBox(
                              width: tileWidth,
                              child: _recentSetButton(context, set, books),
                            ),
                        ],
                      );
                    },
                  );
                },
              ),
            ],
          );
        },
      );
    },
  );
}

Widget _recentSetButton(
  BuildContext context,
  _RecentSet set,
  List<LibraryBook> books,
) {
  final source = set.words.first;
  final book = books
      .where(
        (book) => source.bookId != null
            ? book.id == source.bookId
            : book.title == source.bookTitle,
      )
      .singleOrNull;
  return Tooltip(
    message: 'Open ${set.book} · ${set.title} in flashcards',
    child: OutlinedButton(
      onPressed: () => launchStudy(
        context,
        set.words,
        StudyMode.flashcards,
        title: set.title,
      ),
      style: OutlinedButton.styleFrom(
        alignment: Alignment.centerLeft,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      ),
      child: Row(
        children: [
          CollectionCover(title: set.book, book: book, width: 64, height: 96),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(set.book, maxLines: 2, overflow: TextOverflow.ellipsis),
                Text(
                  '${set.title} · ${set.words.length} ${set.words.length == 1 ? 'word' : 'words'}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

typedef _RecentSet = ({
  String book,
  String title,
  List<CapturedWord> words,
  DateTime updated,
});

List<_RecentSet> _recentSets(List<CapturedWord> words) {
  final sets = <_RecentSet>[];
  for (final collection in WordCollection.group(words)) {
    for (final (title, batch) in _studySets(collection)) {
      final ready = batch.where((w) => w.hasTranslation).toList();
      if (ready.isEmpty) continue;
      final updated = batch
          .expand(
            (word) => [
              word.addedAt,
              if (word.lastReview != null) word.lastReview!,
            ],
          )
          .reduce((a, b) => a.isAfter(b) ? a : b);
      sets.add((
        book: collection.title,
        title: title,
        words: ready,
        updated: updated,
      ));
    }
  }
  sets.sort((a, b) {
    final date = b.updated.compareTo(a.updated);
    if (date != 0) return date;
    final book = a.book.compareTo(b.book);
    return book != 0 ? book : a.title.compareTo(b.title);
  });
  return sets.take(3).toList();
}
