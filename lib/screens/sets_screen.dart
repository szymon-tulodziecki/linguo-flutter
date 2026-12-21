import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../data/captured_word.dart';
import '../data/collection_options.dart';
import '../data/learning_path.dart';
import '../data/set_catalog.dart';
import '../data/word_collection.dart';
import '../data/library_book.dart';
import '../services/library_service.dart';

import '../utils/plural.dart';
import '../widgets/sets/collection_welcome.dart';
import 'dictionary_tab.dart';
import '../widgets/adaptive_paged_body.dart';
import '../services/study_preferences.dart';
import '../widgets/catalog_search.dart';
import 'set_editor_screen.dart';
import '../widgets/sets/current_set_card.dart';
import '../widgets/sets/set_catalog_rows.dart';
import '../widgets/sets/set_sort_menu.dart';
import '../widgets/sets/set_stage_action.dart';
import 'study_launcher.dart';
import '../app/study_scope.dart';
import '../services/study.dart';

class SetsScreen extends StatefulWidget {
  const SetsScreen({
    super.key,
    required this.onOpenLibrary,
    this.loadWords,
    this.loadBooks,
  });
  final VoidCallback onOpenLibrary;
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
  bool _saving = false;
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
    if (!mounted) return;
    setState(() {
      if (_words == null) {
        _expanded.addAll([?_preferences.path(words).current?.collection.id]);
      }
      _words = words;
    });
    unawaited(_reloadCovers());
  }

  Future<void> _reloadCovers() async {
    final books =
        await (widget.loadBooks ?? () => LibraryService.load(_study.account))();
    if (mounted) setState(() => _books = books);
  }

  Future<bool> _save(Future<void> Function() change) async {
    if (_saving || !mounted) return false;
    setState(() => _saving = true);
    try {
      await change();
      return true;
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not save changes. Try again.')),
        );
      }
      return false;
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _openSet(WordCollection collection, String setId) =>
      _open(SetEditorScreen(collection: collection, setId: setId));

  Widget _setRow(LearningPath path, CatalogEntry entry, SetCopy set) {
    final item = path.find((collection: entry.collection.id, set: set.id))!;
    return SetTile(
      title: set.title,
      subtitle: setStatus(item),
      icon: Icons.chevron_right,
      onTap: () => _openSet(entry.collection, set.id),
      action: SetStageAction(
        stage: path.stageOf(item),
        onPractise: _practise(path),
        onLearn: _saving
            ? null
            : () =>
                  _save(() => _preferences.learnSet(entry.collection, set.id)),
      ),
    );
  }

  VoidCallback? _practise(LearningPath path) => path.canPractise
      ? () => launchPlan(
          context,
          path.practice,
          title: path.current?.set.title ?? 'Words to relearn',
        )
      : null;

  Widget _currentSet(LearningPath path) {
    final current = path.current;
    return CurrentSetCard(
      current: current,
      next: path.next,
      carried: path.carried,
      onPractise: _practise(path),
      book: current == null
          ? null
          : sourceBook(current.collection.words.first, _books),
      onLearned: _saving ? null : _markLearned,
    );
  }

  Future<void> _markLearned(PathSet item) async {
    final messenger = ScaffoldMessenger.of(context);
    final saved = await _save(
      () => _preferences.markSetLearned(item.collection, item.set.id, _words!),
    );
    if (!saved || !messenger.mounted) return;
    final missed = item.missed;
    final moving = missed == 1 ? 'moves' : 'move';
    messenger.showSnackBar(
      SnackBar(
        persist: false,
        duration: const Duration(seconds: 8),
        content: Text(
          missed == 0
              ? '${item.set.title} is learned.'
              : '${item.set.title} is learned. ${counted(missed, 'word')} you '
                    'missed $moving on with you.',
        ),
        action: SnackBarAction(
          label: 'Undo',
          onPressed: () =>
              _save(() => _preferences.learnSet(item.collection, item.set.id)),
        ),
      ),
    );
  }

  void _open(Widget screen) =>
      Navigator.push(context, MaterialPageRoute<void>(builder: (_) => screen));

  @override
  Widget build(BuildContext context) {
    final words = _words;
    if (words == null) return const Center(child: CircularProgressIndicator());
    final path = _preferences.path(words);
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
      setRow: (entry, set) => _setRow(path, entry, set),
    );
    final welcome = words.isEmpty;
    return AdaptivePagedBody(
      onRefresh: _reload,
      itemExtent: setCatalogRowExtent,
      pageKey: ValueKey('${_query.text}/$_sort'),
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
      header: welcome
          ? [
              CollectionWelcome(
                title: 'Your first collection starts with a book.',
                onOpenLibrary: widget.onOpenLibrary,
              ),
            ]
          : [
              if (_query.text.isEmpty) ...[
                _currentSet(path),
                const SizedBox(height: 12),
              ],
              ..._searchHeader(matchingSetCount(entries), rows.isEmpty),
            ],
      items: rows,
    );
  }

  List<Widget> _searchHeader(int count, bool noRows) => [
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
      searchAction: SetSortMenu(
        sort: _sort,
        onChanged: (sort) => setState(() => _sort = sort),
      ),
    ),
    const SizedBox(height: 12),
    if (noRows) const Text('No matching books or sets'),
  ];
}
