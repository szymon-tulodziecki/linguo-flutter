import 'dart:async';

import 'package:flutter/material.dart';

import '../widgets/sets/study_set_icon.dart';

import '../data/captured_word.dart';
import '../data/word_collection.dart';
import '../data/library_book.dart';
import '../services/library_service.dart';
import '../services/word_service.dart';

import '../theme/surface_layout.dart';
import '../widgets/sets/collection_welcome.dart';
import 'library_screen.dart';
import 'dictionary_tab.dart';
import '../widgets/adaptive_paged_body.dart';
import '../services/study_preferences.dart';
import '../widgets/catalog_search.dart';
import '../widgets/app_popup_menu.dart';
import 'set_editor_screen.dart';
import '../widgets/sets/collection_tile.dart';
import '../widgets/sets/collection_settings.dart';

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
  final _query = TextEditingController();
  final _expanded = <String>{};
  void _changed() => setState(() {});
  @override
  void initState() {
    super.initState();
    studyPreferences.addListener(_changed);
    _reload();
    WordService.revision.addListener(_reload);
  }

  @override
  void dispose() {
    WordService.revision.removeListener(_reload);
    studyPreferences.removeListener(_changed);
    _query.dispose();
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
    if (_words == null) return const Center(child: CircularProgressIndicator());
    final query = _query.text.trim().toLowerCase();
    final rows = <Widget>[];
    var count = 0;
    for (final collection in WordCollection.group(_words!, sort: _sort)) {
      final sets = studyPreferences
          .collection(collection.id)
          .setsFor(collection);
      final matchesBook = collection.title.toLowerCase().contains(query);
      final matches = sets.where(
        (s) => matchesBook || s.title.toLowerCase().contains(query),
      );
      if (matches.isEmpty) continue;
      count += matches.length;
      final expanded = query.isNotEmpty
          ? !_expanded.contains(collection.id)
          : _expanded.contains(collection.id);
      rows.add(
        Padding(
          padding: const EdgeInsets.only(bottom: 6),
          child: CollectionTile(
            collection: collection,
            book: _bookFor(collection),
            count: sets.length,
            expanded: expanded,
            onTap: () => setState(() {
              if (!_expanded.remove(collection.id)) {
                _expanded.add(collection.id);
              }
            }),
          ),
        ),
      );
      if (expanded) {
        rows.add(
          TextButton.icon(
            icon: const Icon(Icons.tune),
            label: const Text('Words per set'),
            onPressed: () => chooseCollectionSize(context, collection),
          ),
        );
        final words = collection.words.map((w) => w.identity).toSet();
        for (final set in matches) {
          rows.add(
            ListTile(
              dense: true,
              contentPadding: const EdgeInsetsDirectional.only(
                start: 28,
                end: 12,
              ),
              leading: const StudySetIcon(),
              title: Text(set.title),
              trailing: const Icon(Icons.chevron_right),
              subtitle: Text('${set.words.where(words.contains).length} words'),
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) =>
                      SetEditorScreen(collection: collection, setId: set.id),
                ),
              ),
            ),
          );
        }
      }
    }
    return AdaptivePagedBody(
      onRefresh: _reload,
      itemExtent: 76,
      pageKey: ValueKey('${_query.text}/$_sort'),
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
      header: [
        if (_words!.isEmpty && isTabletSurface(context))
          CollectionWelcome(
            title: 'Your first collection starts with a book.',
            onOpenLibrary: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => LibraryScreen(loadBooks: widget.loadBooks),
              ),
            ),
          )
        else ...[
          CatalogSearch(
            label: 'SETS',
            hint: 'Search books or sets',
            resultCount: count,
            resultLabel: '$count ${count == 1 ? 'set' : 'sets'}',
            controller: _query,
            onQueryChanged: (_) => setState(_expanded.clear),
            headerAction: TextButton(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => DictionaryTab(loadWords: widget.loadWords),
                ),
              ),
              child: const Text('Vocabulary'),
            ),
            searchAction: AppPopupMenu(
              tooltip: 'Sort collections',
              heading: 'SORT BY',
              icon: Icons.sort,
              actions: [
                for (final (sort, label) in [
                  (SetSort.recent, 'Recently added'),
                  (SetSort.title, 'Book title · A–Z'),
                  (SetSort.due, 'Most words due'),
                ])
                  AppMenuAction(
                    icon: sort == _sort ? Icons.check : Icons.sort,
                    label: label,
                    onPressed: () => setState(() => _sort = sort),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          if (rows.isEmpty)
            Text(_words!.isEmpty ? 'No sets yet' : 'No matching books or sets'),
        ],
      ],
      items: rows,
    );
  }
}
