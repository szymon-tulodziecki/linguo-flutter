import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../data/captured_word.dart';
import '../data/set_catalog.dart';
import '../data/word_collection.dart';
import '../data/library_book.dart';
import '../services/library_service.dart';

import '../theme/surface_layout.dart';
import '../utils/plural.dart';
import '../widgets/sets/collection_welcome.dart';
import 'library_screen.dart';
import 'dictionary_tab.dart';
import '../widgets/adaptive_paged_body.dart';
import '../services/study_preferences.dart';
import '../widgets/catalog_search.dart';
import '../widgets/app_popup_menu.dart';
import 'set_editor_screen.dart';
import '../widgets/sets/set_catalog_rows.dart';
import '../app/study_scope.dart';
import '../services/study.dart';

class SetsScreen extends StatefulWidget {
  const SetsScreen({super.key, this.loadWords, this.loadBooks});
  final Future<List<CapturedWord>> Function()? loadWords;
  final Future<List<LibraryBook>> Function()? loadBooks;
  @override
  State<SetsScreen> createState() => _SetsScreenState();
}

class _SetsScreenState extends State<SetsScreen> {
  late final Study _study = StudyScope.of(context);
  List<CapturedWord>? _words;
  List<LibraryBook> _books = const [];
  SetSort _sort = SetSort.recent;
  final _query = TextEditingController();
  final _expanded = <String>{};
  late final StudyPreferences _preferences = _study.preferences;
  void _changed() => setState(() {});
  @override
  void initState() {
    super.initState();
    _preferences.addListener(_changed);
    _reload();
    _study.words.revision.addListener(_reload);
  }

  @override
  void dispose() {
    _study.words.revision.removeListener(_reload);
    _preferences.removeListener(_changed);
    _query.dispose();
    super.dispose();
  }

  Future<void> _reload() async {
    final words = await (widget.loadWords ?? _study.words.load)();
    if (mounted) setState(() => _words = words);
    unawaited(_reloadCovers());
  }

  Future<void> _reloadCovers() async {
    final books =
        await (widget.loadBooks ?? () => LibraryService.load(_study.account))();
    if (mounted) setState(() => _books = books);
  }

  void _open(Widget screen) =>
      Navigator.push(context, MaterialPageRoute(builder: (_) => screen));

  @override
  Widget build(BuildContext context) {
    final words = _words;
    if (words == null) return const Center(child: CircularProgressIndicator());
    final entries = buildCatalog(
      words,
      sort: _sort,
      optionsFor: _preferences.collection,
      query: _query.text,
      books: _books,
    );
    final rows = setCatalogRows(
      entries: entries,
      query: _query.text,
      toggled: _expanded,
      books: _books,
      onToggle: (id) => setState(() {
        if (!_expanded.remove(id)) _expanded.add(id);
      }),
      setRow: (entry, set) => SetTile(
        title: set.title,
        subtitle: counted(entry.wordCount(set), 'word'),
        icon: Icons.chevron_right,
        onTap: () =>
            _open(SetEditorScreen(collection: entry.collection, setId: set.id)),
      ),
    );
    final welcome = words.isEmpty && isTabletSurface(context);
    return AdaptivePagedBody(
      onRefresh: _reload,
      itemExtent: setCatalogRowExtent,
      pageKey: ValueKey('${_query.text}/$_sort'),
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
      header: welcome
          ? [
              CollectionWelcome(
                title: 'Your first collection starts with a book.',
                onOpenLibrary: () =>
                    _open(LibraryScreen(loadBooks: widget.loadBooks)),
              ),
            ]
          : _searchHeader(matchingSetCount(entries), rows.isEmpty, words),
      items: rows,
    );
  }

  List<Widget> _searchHeader(
    int count,
    bool noRows,
    List<CapturedWord> words,
  ) => [
    CatalogSearch(
      label: 'SETS',
      hint: 'Search books or sets',
      resultCount: count,
      resultLabel: counted(count, 'set'),
      controller: _query,
      onQueryChanged: (_) => setState(_expanded.clear),
      headerAction: TextButton(
        onPressed: () => _open(DictionaryTab(loadWords: widget.loadWords)),
        child: const Text('Vocabulary'),
      ),
      searchAction: _sortMenu(),
    ),
    const SizedBox(height: 12),
    if (noRows)
      Text(words.isEmpty ? 'No sets yet' : 'No matching books or sets'),
  ];

  Widget _sortMenu() => AppPopupMenu(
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
  );
}
