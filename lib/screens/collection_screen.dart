import 'package:flutter/material.dart';

import '../data/captured_word.dart';
import '../data/word_collection.dart';
import '../services/word_service.dart';
import '../theme/app_theme.dart';
import '../theme/eink_theme.dart';
import '../widgets/adaptive_paged_body.dart';
import '../widgets/sets/batch_card.dart';
import '../widgets/sets/collection_settings.dart';
import '../widgets/section_banner.dart';
import '../services/study_preferences.dart';
import 'study_launcher.dart';

class CollectionScreen extends StatefulWidget {
  const CollectionScreen({
    super.key,
    required this.id,
    required this.title,
    this.loadWords,
    this.initialMode = StudyMode.typing,
    this.preferences,
  });
  final String id;
  final String title;
  final Future<List<CapturedWord>> Function()? loadWords;
  final StudyMode initialMode;
  final StudyPreferences? preferences;
  @override
  State<CollectionScreen> createState() => _CollectionScreenState();
}

class _CollectionScreenState extends State<CollectionScreen> {
  StudyPreferences get _preferences => widget.preferences ?? studyPreferences;
  WordCollection? _collection;
  bool _loaded = false;
  @override
  void initState() {
    super.initState();
    _reload();
    WordService.revision.addListener(_reload);
    _preferences.addListener(_preferencesChanged);
  }

  @override
  void dispose() {
    WordService.revision.removeListener(_reload);
    _preferences.removeListener(_preferencesChanged);
    super.dispose();
  }

  void _preferencesChanged() {
    if (mounted) setState(() {});
  }

  Future<void> _duplicate(String title, List<CapturedWord> words) async {
    try {
      await _preferences.duplicate(
        widget.id,
        title,
        words.map((w) => w.identity),
      );
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not copy set. Try again.')),
        );
      }
    }
  }

  Future<void> _removeCopy(String id) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Remove this copy?'),
        content: const Text(
          'The original words and review history stay in your collection.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Remove copy'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await _preferences.removeCopy(widget.id, id);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not remove copy. Try again.')),
        );
      }
    }
  }

  Future<void> _reload() async {
    final words = await (widget.loadWords ?? WordService.load)();
    if (mounted) {
      setState(() {
        _collection = WordCollection.group(words)
            .where((c) => c.id == widget.id)
            .firstOrNull;
        _loaded = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final options = _preferences.collection(widget.id);
    final batches =
        _collection?.batchesOf(options.size) ?? <List<CapturedWord>>[];
    final byId = {
      for (final w in _collection?.words ?? <CapturedWord>[]) w.identity: w,
    };
    return Scaffold(
      appBar: AppBar(title: Text(widget.title)),
      body: !_loaded
          ? const Center(child: CircularProgressIndicator())
          : AdaptivePagedBody(
              padding: EdgeInsets.all(isEink(context) ? 16 : 24),
              itemExtent: isEink(context) ? 340 : 520,
              pageKey: ValueKey(options.size),
              header: [
                if (isEink(context))
                  Text(
                    '${_collection?.words.length ?? 0} words · ${batches.length} sets',
                    style: const TextStyle(fontSize: 16),
                  )
                else
                  SectionBanner(
                    title: 'One book. Your own collection.',
                    subtitle:
                        '${_collection?.words.length ?? 0} words, organised into sets of ${options.size}.',
                  ),
                CollectionSettings(id: widget.id, preferences: _preferences),
                SizedBox(height: isEink(context) ? 8 : 24),
                if (batches.isEmpty) const Text('This collection is empty.'),
              ],
              items: [
                for (var i = 0; i < batches.length; i++)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: BatchCard(
                      key: ValueKey('${options.size}:$i'),
                      index: i,
                      words: batches[i],
                      size: options.size,
                      initialMode: widget.initialMode,
                      onDuplicate: () => _duplicate('Set ${i + 1}', batches[i]),
                    ),
                  ),
                if (options.copies.isNotEmpty && !isEink(context))
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 16),
                    child: Text(
                      'Your copies',
                      style: TextStyle(fontFamily: bookFont, fontSize: 24),
                    ),
                  ),
                for (final copy in options.copies)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: BatchCard(
                      key: ValueKey(copy.id),
                      index: 0,
                      title: copy.title,
                      size: copy.words.length,
                      words: copy.words
                          .map((id) => byId[id])
                          .whereType<CapturedWord>()
                          .toList(),
                      initialMode: widget.initialMode,
                      onDuplicate: () => _duplicate(
                        copy.title,
                        copy.words
                            .map((id) => byId[id])
                            .whereType<CapturedWord>()
                            .toList(),
                      ),
                      onRemoveCopy: () => _removeCopy(copy.id),
                    ),
                  ),
              ],
            ),
    );
  }
}
