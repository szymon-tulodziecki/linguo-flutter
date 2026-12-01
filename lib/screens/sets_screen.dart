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
import 'library_screen.dart';
import 'dictionary_tab.dart';
import '../widgets/adaptive_paged_body.dart';
import '../widgets/section_banner.dart';
import '../widgets/sets/collection_tile.dart';

class SetsScreen extends StatefulWidget {
  const SetsScreen({super.key, this.loadWords, this.loadBooks});
  final Future<List<CapturedWord>> Function()? loadWords;
  final Future<List<LibraryBook>> Function()? loadBooks;
  @override
  State<SetsScreen> createState() => _SetsScreenState();
}

class _SetsScreenState extends State<SetsScreen> {
  List<CapturedWord>? _words;
  List<LibraryBook> _books = const [];
  SetSort _sort = SetSort.recent;
  String _query = '';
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
    final collections = WordCollection.group(_words ?? [], sort: _sort)
        .where((c) => c.title.toLowerCase().contains(_query.toLowerCase()))
        .toList();
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: _words == null
          ? const Center(child: CircularProgressIndicator())
          : AdaptivePagedBody(
              gridTileWidth: 295,
              gridTileHeight: 260,
              onRefresh: _reload,
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
              itemExtent: isEink(context) ? 122 : 136,
              pageKey: ValueKey('$_query/$_sort'),
              header: [
                if (_words!.isNotEmpty || !isTabletSurface(context)) ...[
                  const SectionBanner(
                    title: 'Your collections',
                    subtitle: 'Words grouped by book.',
                  ),
                  const SizedBox(height: 12),
                ],
                if (_words!.isNotEmpty || !isTabletSurface(context)) ...[
                  TextField(
                    onChanged: (value) => setState(() => _query = value),
                    decoration: const InputDecoration(
                      hintText: 'Find a book',
                      prefixIcon: Icon(Icons.search),
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (_words!.isNotEmpty)
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(
                        onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) =>
                                DictionaryTab(loadWords: widget.loadWords),
                          ),
                        ),
                        child: const Text('Vocabulary'),
                      ),
                    ),
                  DropdownButton<SetSort>(
                    value: _sort,
                    isExpanded: true,
                    items: const [
                      DropdownMenuItem(
                        value: SetSort.recent,
                        child: Text('Recently added'),
                      ),
                      DropdownMenuItem(
                        value: SetSort.title,
                        child: Text('Book title · A–Z'),
                      ),
                      DropdownMenuItem(
                        value: SetSort.due,
                        child: Text('Most words due'),
                      ),
                    ],
                    onChanged: (value) => setState(() => _sort = value!),
                  ),
                  const SizedBox(height: 16),
                ],
                if (_words!.isEmpty && isTabletSurface(context))
                  CollectionWelcome(
                    title: 'Your first collection starts with a book.',
                    onOpenLibrary: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) =>
                            LibraryScreen(loadBooks: widget.loadBooks),
                      ),
                    ),
                  ),
                if (collections.isEmpty &&
                    !(_words!.isEmpty && isTabletSurface(context)))
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 24),
                    child: Column(
                      children: [
                        Icon(
                          Icons.collections_bookmark_outlined,
                          size: 40,
                          color: paperInk(context, teal),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          _words!.isEmpty ? 'No sets yet' : 'No matching books',
                          style: const TextStyle(fontSize: 20),
                        ),
                      ],
                    ),
                  ),
              ],
              items: [
                for (final collection in collections)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: CollectionTile(
                      collection: collection,
                      loadWords: widget.loadWords,
                      book: _bookFor(collection),
                    ),
                  ),
              ],
            ),
    );
  }
}
