import 'dart:async';

import 'package:flutter/material.dart';

import '../data/captured_word.dart';
import '../data/word_collection.dart';
import '../data/library_book.dart';
import '../services/library_service.dart';
import '../services/word_service.dart';
import '../theme/app_theme.dart';
import '../theme/eink_theme.dart';
import '../theme/surface_layout.dart';
import '../widgets/sets/collection_welcome.dart';
import '../widgets/adaptive_paged_body.dart';
import '../widgets/language_picker.dart';
import '../widgets/learning/learning_intro.dart';
import '../widgets/sets/collection_tile.dart';
import 'dictionary_tab.dart';
import 'library_screen.dart';
import 'study_launcher.dart';

class FlashcardsTab extends StatefulWidget {
  const FlashcardsTab({
    super.key,
    this.loadWords,
    this.loadBooks,
    this.onOpenLibrary,
  });
  final Future<List<CapturedWord>> Function()? loadWords;
  final Future<List<LibraryBook>> Function()? loadBooks;
  final VoidCallback? onOpenLibrary;
  @override
  State<FlashcardsTab> createState() => _FlashcardsTabState();
}

class _FlashcardsTabState extends State<FlashcardsTab> {
  List<CapturedWord>? _words;
  List<LibraryBook> _books = const [];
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
    unawaited(_reloadCovers());
  }

  Future<void> _reloadCovers() async {
    final books = await (widget.loadBooks ?? LibraryService.load)();
    if (mounted) setState(() => _books = books);
  }

  LibraryBook? _bookFor(WordCollection collection) {
    final id = collection.id.split('|').first;
    for (final book in _books) {
      if (book.id == id) return book;
    }
    return null;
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
        body: _words == null
            ? const Center(child: CircularProgressIndicator())
            : AdaptivePagedBody(
                gridTileWidth: 295,
                gridTileHeight: 260,
                padding: EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: isEink(context) ? 12 : 20,
                ),
                itemExtent: 136,
                pageKey: ValueKey('$_mode/$_sort'),
                header: [
                  LearningIntro(mode: _mode),
                  SizedBox(height: isEink(context) ? 12 : 24),
                  if (collections.isEmpty && isTabletSurface(context))
                    CollectionWelcome(
                      title: 'Build your first set',
                      onOpenLibrary:
                          widget.onOpenLibrary ??
                          () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) =>
                                  LibraryScreen(loadBooks: widget.loadBooks),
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
                                  DictionaryTab(loadWords: widget.loadWords),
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
                        mode: _mode,
                        loadWords: widget.loadWords,
                        book: _bookFor(collection),
                      ),
                    ),
                ],
              ),
      ),
    );
  }
}
