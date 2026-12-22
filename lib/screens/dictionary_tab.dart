import 'package:material_ui/material_ui.dart';

import '../data/captured_word.dart';
import '../data/trash.dart';
import '../theme/app_theme.dart';
import '../theme/eink_theme.dart';
import '../widgets/paged_items.dart';
import '../widgets/empty_art.dart';
import '../widgets/sentence_span.dart';
import '../widgets/word_editor.dart';
import '../app/study_scope.dart';
import '../services/study.dart';

class DictionaryTab extends StatefulWidget {
  const DictionaryTab({super.key, this.loadWords});

  final Future<List<CapturedWord>> Function()? loadWords;

  @override
  State<DictionaryTab> createState() => _DictionaryTabState();
}

class _DictionaryTabState extends State<DictionaryTab> {
  late final Study _study = StudyScope.of(context);
  String _query = '';
  List<CapturedWord>? _words;

  @override
  void initState() {
    super.initState();
    _reload();
    _study.words.revision.addListener(_reload);
  }

  @override
  void dispose() {
    _study.words.revision.removeListener(_reload);
    super.dispose();
  }

  Future<void> _reload() async {
    final words = await (widget.loadWords ?? _study.words.load)();
    if (mounted) setState(() => _words = words);
  }

  static bool _matches(CapturedWord word, String query) =>
      word.word.toLowerCase().contains(query) ||
      (word.translation ?? '').toLowerCase().contains(query);

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: Colors.transparent,
    appBar: AppBar(title: const Text('Words')),
    body: Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
          child: SearchBar(
            hintText: 'Search words',
            leading: const Icon(Icons.search),
            elevation: const WidgetStatePropertyAll(0),
            onChanged: (v) => setState(() => _query = v),
          ),
        ),
        Expanded(child: _list(context)),
      ],
    ),
  );

  Widget _list(BuildContext context) {
    final all = _words;
    if (all == null) return const Center(child: CircularProgressIndicator());
    if (all.isEmpty) return const _NoWords();
    final query = _query.toLowerCase();
    final words = all.where((word) => _matches(word, query)).toList();
    if (words.isEmpty) return const Center(child: Text('Nothing matches.'));
    if (!isEink(context)) {
      return ListView.separated(
        padding: const EdgeInsets.only(bottom: 24),
        itemCount: words.length,
        separatorBuilder: (_, _) => const Divider(height: 1),
        itemBuilder: (context, i) => _WordTile(word: words[i]),
      );
    }
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: PagedItems(
        key: ValueKey(_query),
        itemExtent: 88,
        items: [for (final word in words) _WordTile(word: word)],
      ),
    );
  }
}

class _NoWords extends StatelessWidget {
  const _NoWords();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const EmptyArt(
              asset: 'assets/icons/icons8-translator-pulsar-gradient/icons8-translator-144.svg',
              fallback: Icons.translate_outlined,
            ),
            const SizedBox(height: 20),
            const Text(
              'No words yet',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            Text(
              'Tap a word while reading to keep it here.',
              textAlign: TextAlign.center,
              style: TextStyle(color: scheme.onSurfaceVariant),
            ),
          ],
        ),
      ),
    );
  }
}

class _WordTile extends StatelessWidget {
  const _WordTile({required this.word});

  final CapturedWord word;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    final dotColor = switch (word.state) {
      WordState.fresh => rubric,
      WordState.learning => amber,
      WordState.known => moss,
    };

    final days = word.daysUntilDue;
    final due = switch (days) {
      0 => 'today',
      1 => 'tomorrow',
      _ => 'za $days dni',
    };

    return ListTile(
      leading: Container(
        width: 8,
        height: 8,
        margin: const EdgeInsets.only(top: 8),
        decoration: BoxDecoration(color: dotColor, shape: BoxShape.circle),
      ),
      horizontalTitleGap: 14,
      minLeadingWidth: 8,
      title: Text(
        word.word,
        maxLines: isEink(context) ? 1 : null,
        overflow: isEink(context) ? TextOverflow.ellipsis : null,
        style: const TextStyle(
          fontFamily: bookFont,
          fontSize: 18,
          fontWeight: FontWeight.w600,
        ),
      ),
      subtitle: Text(
        word.translation ?? 'no translation yet',
        maxLines: isEink(context) ? 2 : null,
        overflow: isEink(context) ? TextOverflow.ellipsis : null,
      ),
      trailing: Text(
        due,
        style: TextStyle(fontSize: 13, color: scheme.onSurfaceVariant),
      ),
      onTap: () => _showContext(context, word),
    );
  }

  Future<void> _trash(BuildContext context, CapturedWord word) async {
    final messenger = ScaffoldMessenger.of(context);
    var message = 'Moved to the trash in Sets for $trashDays days.';
    try {
      await StudyScope.of(context).words.trash(word);
    } catch (_) {
      message = 'Could not remove the word. Try again.';
    }
    messenger.showSnackBar(SnackBar(content: Text(message)));
  }

  void _showContext(BuildContext context, CapturedWord word) {
    final parentContext = context;
    final scheme = Theme.of(context).colorScheme;
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (context) => SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Text(
                  word.word,
                  style: TextStyle(
                    fontFamily: bookFont,
                    fontSize: 26,
                    fontWeight: FontWeight.w600,
                    color: scheme.onSurface,
                  ),
                ),
                if (word.partOfSpeech != null) ...[
                  const SizedBox(width: 10),
                  Text(
                    word.partOfSpeech!,
                    style: TextStyle(color: scheme.onSurfaceVariant),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 6),
            Text(
              word.translation ?? 'no translation yet',
              style: TextStyle(fontSize: 17, color: scheme.primary),
            ),
            if (word.translationSource == TranslationSource.word) ...[
              const SizedBox(height: 4),
              Text(
                'Translated without context',
                style: TextStyle(fontSize: 13, color: scheme.onSurfaceVariant),
              ),
            ],
            const SizedBox(height: 20),
            Text(
              word.bookTitle == null ? 'IN CONTEXT' : 'FROM',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.6,
                color: scheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 8),
            Text.rich(
              sentenceSpan(
                context,
                word.sentence,
                word.word,
                bookTextStyle(context).copyWith(fontSize: 16),
              ),
            ),
            if (word.bookTitle != null) ...[
              const SizedBox(height: 12),
              Text(
                word.bookTitle!,
                style: TextStyle(fontSize: 13, color: scheme.onSurfaceVariant),
              ),
            ],
            const SizedBox(height: 24),
            TextButton.icon(
              onPressed: () {
                Navigator.pop(context);
                editWord(parentContext, word);
              },
              icon: const Icon(Icons.edit_outlined),
              label: const Text('Edit translation'),
            ),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () {
                  Navigator.pop(context);
                  _trash(parentContext, word);
                },
                icon: const Icon(Icons.delete_outline),
                label: const Text('Remove word'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
