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
                      final columns = (width / 270).floor().clamp(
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
  final book = _sourceBook(set.words.first, books);
  final quizReady =
      set.words.map((word) => word.translation!.trim()).toSet().length >= 2;
  void open(StudyMode mode) =>
      launchStudy(context, set.words, mode, title: set.title);
  return Material(
    color: isEink(context) ? Colors.white : glassFill,
    shape: RoundedRectangleBorder(
      side: BorderSide(color: paperInk(context, rule)),
      borderRadius: BorderRadius.circular(14),
    ),
    clipBehavior: Clip.antiAlias,
    child: Padding(
      padding: const EdgeInsets.all(6),
      child: Row(
        children: [
          InkWell(
            onTap: () => open(StudyMode.flashcards),
            child: CollectionCover(
              title: set.book,
              book: book,
              width: 64,
              height: 96,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                InkWell(
                  onTap: () => open(StudyMode.flashcards),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        set.book,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      Text(
                        '${set.title} · ${set.words.length} ${set.words.length == 1 ? 'word' : 'words'}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                Wrap(
                  alignment: WrapAlignment.end,
                  children: [
                    for (final mode in StudyMode.values)
                      IconButton(
                        tooltip: mode == StudyMode.quiz && !quizReady
                            ? 'Quiz needs two different translations'
                            : mode.label,
                        iconSize: 18,
                        onPressed: mode == StudyMode.quiz && !quizReady
                            ? null
                            : () => open(mode),
                        icon: Icon(switch (mode) {
                          StudyMode.typing => Icons.keyboard_outlined,
                          StudyMode.flashcards => Icons.style_outlined,
                          StudyMode.quiz => Icons.fact_check_outlined,
                        }),
                      ),
                  ],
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
