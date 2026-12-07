import 'package:flutter/material.dart';

import '../data/captured_word.dart';
import '../data/collection_options.dart';
import '../data/word_collection.dart';
import '../services/study_preferences.dart';
import '../services/word_service.dart';
import '../utils/word_text.dart';
import '../theme/app_theme.dart';
import '../theme/eink_theme.dart';
import '../widgets/sets/set_options_menu.dart';
import '../widgets/sets/set_edit_dialogs.dart';
import '../widgets/sets/set_word_row.dart';

class SetEditorScreen extends StatefulWidget {
  const SetEditorScreen({
    super.key,
    required this.collection,
    required this.setId,
  });
  final WordCollection collection;
  final String setId;
  @override
  State<SetEditorScreen> createState() => _SetEditorScreenState();
}

class _SetEditorScreenState extends State<SetEditorScreen> {
  late WordCollection collection = widget.collection;
  bool saving = false;
  List<SetCopy> get sets =>
      studyPreferences.collection(collection.id).setsFor(collection);

  Future<void> save(Future<void> Function() change) async {
    if (saving) return;
    setState(() => saving = true);
    try {
      await change();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not save changes. Try again.')),
        );
      }
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  Future<void> addWord([CapturedWord? template]) async {
    final entry = await showAddWordDialog(
      context,
      template: template,
      existing: collection.words.map((word) => word.word).toSet(),
    );
    if (entry == null || !mounted) return;
    await save(() async {
      final source = collection.words.first;
      final now = DateTime.now();
      final word = CapturedWord(
        word: WordText.normalize(entry.$1),
        translation: entry.$2,
        sentence: '',
        bookId: source.bookId,
        bookTitle: source.bookTitle,
        sourceLanguage: source.sourceLanguage,
        targetLanguage: source.targetLanguage,
        addedAt: now,
        due: now,
      );
      final previous = collection.words
          .where((w) => w.identity == word.identity)
          .firstOrNull;
      await WordService.edit((store, preferences) async {
        await preferences.editSets(
          collection,
          (sets) => [
            for (final set in sets)
              if (set.id == widget.setId)
                SetCopy(
                  id: set.id,
                  title: set.title,
                  words: {...set.words, word.identity}.toList(),
                )
              else
                set,
          ],
        );
        final added = previous == null && await store.add(word);
        if (!added) {
          if (template != null) throw StateError('This word already exists.');
          await store.update(word, translation: entry.$2);
        }
      });
      collection = WordCollection(
        id: collection.id,
        title: collection.title,
        words: [
          for (final w in collection.words)
            if (w.identity != word.identity)
              w
            else
              w.copyWith(translation: entry.$2),
          if (previous == null) word,
        ],
      );
    });
  }

  Future<void> merge() async {
    final currentIds = collection.words.map((w) => w.identity).toSet();
    final selected = await chooseSetsToMerge(
      context,
      sets,
      widget.setId,
      currentIds,
    );
    if (selected == null || !mounted) return;
    await save(
      () => studyPreferences.mergeSets(collection, widget.setId, selected),
    );
  }

  Future<void> remove(CapturedWord word) => save(() async {
    final id = widget.setId;
    final index = sets
        .firstWhere((s) => s.id == id)
        .words
        .indexOf(word.identity);
    await studyPreferences.removeSetWord(collection, id, word.identity);
    if (!mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    messenger.removeCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        content: Text('Removed “${word.word}” from set'),
        action: SnackBarAction(
          label: 'Undo',
          onPressed: () async {
            try {
              await studyPreferences.restoreSetWord(
                collection,
                id,
                word.identity,
                index,
              );
              if (mounted) setState(() {});
            } catch (_) {
              if (messenger.mounted) {
                messenger.showSnackBar(
                  const SnackBar(content: Text('Could not restore word.')),
                );
              }
            }
          },
        ),
      ),
    );
  });

  @override
  Widget build(BuildContext context) {
    final set = sets.where((s) => s.id == widget.setId).firstOrNull;
    if (set == null) return const SizedBox.shrink();
    final byId = {for (final word in collection.words) word.identity: word};
    final words = set.words
        .map((id) => byId[id])
        .whereType<CapturedWord>()
        .toList();
    const horizontalInset = 16.0;
    return Scaffold(
      appBar: AppBar(
        centerTitle: false,
        title: Text(set.title, maxLines: 1, overflow: TextOverflow.ellipsis),
        actionsPadding: const EdgeInsetsDirectional.only(end: horizontalInset),
        actions: [
          if (saving)
            const SizedBox.square(
              dimension: 24,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          else
            SetOptionsMenu(
              set: set,
              collection: collection,
              save: save,
              onMerge: sets.length > 1 ? merge : null,
              onDeleted: () => Navigator.pop(context),
            ),
        ],
      ),
      body: AbsorbPointer(
        absorbing: saving,
        child: ListView(
          padding: const EdgeInsets.symmetric(horizontal: horizontalInset),
          children: [
            Row(
              children: [
                Expanded(
                  child: Text('${collection.title} · ${words.length} words'),
                ),
                FilledButton.tonalIcon(
                  onPressed: addWord,
                  icon: const Icon(Icons.add),
                  label: const Text('Add word'),
                ),
              ],
            ),
            if (words.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Container(
                  decoration: BoxDecoration(
                    color: isEink(context)
                        ? Colors.white
                        : const Color(0xFFE3EBDF),
                    border: Border.all(color: paperInk(context, rule)),
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(10),
                    ),
                  ),
                  padding: const EdgeInsets.symmetric(vertical: 9),
                  child: DefaultTextStyle(
                    style: Theme.of(context).textTheme.labelLarge!.copyWith(
                      fontWeight: FontWeight.w700,
                      color: paperInk(context, coral),
                    ),
                    child: SetWordColumns(
                      source: Text(
                        'Word · ${words.first.sourceLanguage.toUpperCase()}',
                        textAlign: TextAlign.center,
                      ),
                      translation: Text(
                        'Translation · ${words.first.targetLanguage.toUpperCase()}',
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
                ),
              ),
            for (final word in words)
              SetWordRow(
                key: ValueKey(word.identity),
                word: word,
                onDuplicate: () => addWord(word),
                onRemove: () => remove(word),
                onSave: (translation) async {
                  await WordService.setTranslation(word, translation);
                  if (!mounted) return;
                  setState(() {
                    collection = WordCollection(
                      id: collection.id,
                      title: collection.title,
                      words: [
                        for (final item in collection.words)
                          if (item.identity == word.identity)
                            item.copyWith(translation: translation)
                          else
                            item,
                      ],
                    );
                  });
                },
              ),
          ],
        ),
      ),
    );
  }
}
