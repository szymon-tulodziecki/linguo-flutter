part of 'flashcards_tab.dart';

class _LearningProgress extends StatefulWidget {
  const _LearningProgress({required this.load, required this.onOpenLibrary});
  final Future<List<CapturedWord>> Function() load;
  final VoidCallback onOpenLibrary;

  @override
  State<_LearningProgress> createState() => _LearningProgressState();
}

class _LearningProgressState extends State<_LearningProgress> {
  late Future<List<CapturedWord>> _words;

  @override
  void initState() {
    super.initState();
    _words = widget.load();
    WordService.revision.addListener(_reload);
  }

  void _reload() => setState(() => _words = widget.load());

  @override
  void dispose() {
    WordService.revision.removeListener(_reload);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<List<CapturedWord>>(
    future: _words,
    builder: (context, snapshot) {
      if (snapshot.hasError) {
        return TextButton(
          onPressed: _reload,
          child: const Text('Reload practice summary'),
        );
      }
      if (!snapshot.hasData) return const SizedBox.shrink();
      final words = snapshot.requireData;
      if (words.isEmpty) {
        return ListTile(
          contentPadding: const EdgeInsets.symmetric(horizontal: 4),
          title: Text(
            'Start with a book',
            style: TextStyle(
              fontFamily: bookFont,
              fontSize: 22,
              color: paperInk(context, ink),
            ),
          ),
          subtitle: const Text(
            'Save a word as you read to build your first practice set.',
          ),
          trailing: Icon(
            Icons.arrow_forward_rounded,
            color: paperInk(context, coral),
          ),
          onTap: widget.onOpenLibrary,
        );
      }
      final ready = words.where((word) => word.hasTranslation);
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Practice overview',
            style: TextStyle(
              fontFamily: bookFont,
              fontSize: 22,
              color: paperInk(context, ink),
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 28,
            runSpacing: 12,
            children: [
              for (final (value, label) in [
                (ready.length, 'Ready to practise'),
                (ready.where((word) => word.isDue).length, 'Due now'),
                (
                  ready.where((word) => word.state == WordState.known).length,
                  'Known',
                ),
              ])
                Semantics(
                  container: true,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '$value',
                        style: TextStyle(
                          fontFamily: bookFont,
                          fontSize: 28,
                          color: paperInk(context, coral),
                        ),
                      ),
                      Text(label),
                    ],
                  ),
                ),
            ],
          ),
        ],
      );
    },
  );
}
