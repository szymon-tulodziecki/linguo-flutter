import 'package:flutter/material.dart';

import '../data/captured_word.dart';
import '../data/word_collection.dart';
import '../services/word_service.dart';
import '../theme/app_theme.dart';
import '../widgets/language_picker.dart';
import '../widgets/learning/learning_intro.dart';
import '../widgets/learning/learning_set_tile.dart';
import 'dictionary_tab.dart';
import 'library_screen.dart';
import 'study_launcher.dart';

class FlashcardsTab extends StatefulWidget {
  const FlashcardsTab({super.key, this.loadWords, this.onOpenLibrary});
  final Future<List<CapturedWord>> Function()? loadWords;
  final VoidCallback? onOpenLibrary;
  @override
  State<FlashcardsTab> createState() => _FlashcardsTabState();
}

class _FlashcardsTabState extends State<FlashcardsTab> {
  List<CapturedWord>? _words;
  bool _dueOnly = false;
  StudyMode _mode = StudyMode.typing;
  SetSort _sort = SetSort.due;

  @override
  void initState() {
    super.initState();
    _reload();
    WordService.revision.addListener(_reload);
  }

  @override
  void dispose() {
    WordService.revision.removeListener(_reload);
    super.dispose();
  }

  Future<void> _reload() async {
    final words = await (widget.loadWords ?? WordService.load)();
    if (mounted) setState(() => _words = words);
  }

  @override
  Widget build(BuildContext context) {
    final collections = WordCollection.group(_words ?? [], sort: _sort);
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          title: const Text('Learning'),
          actions: const [LanguageButton()],
          bottom: TabBar(
            onTap: (index) => setState(() => _mode = StudyMode.values[index]),
            tabs: const [
              Tab(text: 'Typing', icon: Icon(Icons.keyboard_alt_outlined)),
              Tab(text: 'Flashcards', icon: Icon(Icons.style_outlined)),
              Tab(text: 'Quiz', icon: Icon(Icons.fact_check_outlined)),
            ],
          ),
        ),
        body: _words == null
            ? const Center(child: CircularProgressIndicator())
            : ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  LearningIntro(mode: _mode),
                  const SizedBox(height: 24),
                  if (collections.isEmpty) ...[
                    const Text(
                      'Build your first set',
                      style: TextStyle(fontFamily: bookFont, fontSize: 25),
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      'Open a book and save a word. We collect its translation here, in sets of up to 20 words from each book.',
                      style: TextStyle(color: slate, height: 1.5),
                    ),
                    const SizedBox(height: 20),
                    FilledButton.icon(
                      onPressed:
                          widget.onOpenLibrary ??
                          () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const LibraryScreen(),
                            ),
                          ),
                      icon: const Icon(Icons.auto_stories_outlined),
                      label: const Text('Open library'),
                    ),
                  ] else ...[
                    Row(
                      children: [
                        const Expanded(
                          child: Text(
                            'Your sets',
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
                                  DictionaryTab(loadWords: widget.loadWords),
                            ),
                          ),
                        ),
                      ],
                    ),
                    DropdownButton<SetSort>(
                      value: _sort,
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
                      onChanged: (value) => setState(() => _sort = value!),
                    ),
                    if (_mode != StudyMode.flashcards)
                      SwitchListTile.adaptive(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Only words due'),
                        subtitle: const Text(
                          'Review dates planned locally with FSRS',
                        ),
                        value: _dueOnly,
                        onChanged: (value) => setState(() => _dueOnly = value),
                      ),
                    for (final collection in collections) ...[
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        child: Text(
                          collection.title,
                          style: const TextStyle(
                            fontFamily: bookFont,
                            fontSize: 22,
                          ),
                        ),
                      ),
                      for (final (index, batch) in collection.batches.indexed)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: LearningSetTile(
                            words: batch,
                            index: index,
                            bookTitle: collection.title,
                            mode: _mode,
                            dueOnly: _dueOnly,
                          ),
                        ),
                    ],
                  ],
                ],
              ),
      ),
    );
  }
}
