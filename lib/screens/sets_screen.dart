import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../data/captured_word.dart';
import '../data/collection_options.dart';
import '../data/knowledge.dart';
import '../data/learning_path.dart';
import '../data/set_catalog.dart';
import '../data/study_plan.dart';
import '../data/word_collection.dart';
import '../data/library_book.dart';
import '../services/library_service.dart';
import '../services/review_scheduler.dart';

import '../utils/day.dart';
import '../utils/plural.dart';
import '../widgets/sets/collection_welcome.dart';
import 'dictionary_tab.dart';
import '../widgets/adaptive_paged_body.dart';
import '../services/study_preferences.dart';
import '../widgets/catalog_search.dart';
import 'set_editor_screen.dart';
import '../widgets/sets/scheduled_card.dart';
import '../widgets/sets/set_catalog_rows.dart';
import '../widgets/sets/set_sort_menu.dart';
import '../widgets/sets/set_practice_actions.dart';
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
        _expanded.addAll([?_preferences.path(words).book?.id]);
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

  String _knownOf(Iterable<CapturedWord> words) => Knowledge.of(
    words,
    DateTime.now(),
    recall: ReviewScheduler.recall,
  ).summary;

  Widget _setRow(CatalogEntry entry, SetCopy set) {
    final words = entry.wordsIn(set);
    return SetTile(
      title: set.title,
      subtitle: '${counted(words.length, 'word')} · ${_knownOf(words)}',
      icon: Icons.chevron_right,
      onTap: () => _openSet(entry.collection, set.id),
      action: SetPracticeActions(
        words: words,
        all: _study.account.words,
        onPractise: (mode) =>
            launchStudy(context, words, mode, title: set.title),
      ),
    );
  }

  Widget _scheduled(LearningPath path) {
    final now = DateTime.now();
    final source = path.book;
    final session = StudyPlan.next(path, now: now);
    final ready = session?.unanswered(now).words ?? const [];
    return ScheduledCard(
      collection: source,
      knowledge: Knowledge.of(
        path.bookWords,
        now,
        recall: ReviewScheduler.recall,
      ),
      session: session,
      today: dayOf(now),
      book: source == null ? null : sourceBook(source.words.first, _books),
      onPractise: ready.isEmpty
          ? null
          : () => launchPlan(context, ready, title: 'Scheduled'),
      onChangeBook: path.books.length < 2 || _saving
          ? null
          : () => _changeBook(path),
    );
  }

  Future<void> _changeBook(LearningPath path) async {
    final chosen = await showDialog<WordCollection>(
      context: context,
      builder: (context) => SimpleDialog(
        title: const Text('New words come from'),
        children: [
          for (final item in path.books)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context, item),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      sourceBook(item.words.first, _books)?.title ?? item.title,
                    ),
                  ),
                  if (item.id == path.book?.id) const Icon(Icons.check),
                ],
              ),
            ),
        ],
      ),
    );
    if (chosen == null || chosen.id == path.book?.id) return;
    await _save(() => _preferences.chooseBook(chosen));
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
      noteFor: (entry) =>
          _knownOf({for (final set in entry.sets) ...entry.wordsIn(set)}),
      setRow: _setRow,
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
                _scheduled(path),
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
