part of 'flashcards_tab.dart';

class _StudySetPicker extends StatefulWidget {
  const _StudySetPicker({
    required this.mode,
    required this.loadWords,
    required this.onOpenLibrary,
  });

  final StudyMode mode;
  final Future<List<CapturedWord>> Function() loadWords;
  final VoidCallback onOpenLibrary;

  @override
  State<_StudySetPicker> createState() => _StudySetPickerState();
}

class _StudySetPickerState extends State<_StudySetPicker> {
  late Future<List<CapturedWord>> _words;

  @override
  void initState() {
    super.initState();
    _words = widget.loadWords();
    WordService.revision.addListener(_reload);
  }

  void _reload() => setState(() => _words = widget.loadWords());

  @override
  void dispose() {
    WordService.revision.removeListener(_reload);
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
        return ListenableBuilder(
          listenable: studyPreferences,
          builder: (context, _) => AdaptivePagedBody(
            header: [
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Text(
                  'Choose a set',
                  style: TextStyle(
                    fontFamily: bookFont,
                    fontSize: 24,
                    color: paperInk(context, ink),
                  ),
                ),
              ),
            ],
            itemExtent: 110,
            items: [
              for (final collection in collections)
                ..._setRows(context, collection),
            ],
          ),
        );
      },
    ),
  );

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
          '${collection.title} · ${language.sourceLanguage.toUpperCase()} → ${language.targetLanguage.toUpperCase()}\n$status',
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
