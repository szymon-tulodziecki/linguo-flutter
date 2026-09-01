import 'package:flutter/material.dart';

import '../data/captured_word.dart';
import '../services/word_service.dart';
import '../theme/app_theme.dart';
import '../widgets/empty_art.dart';
import 'typing_review_screen.dart';

class WordSet {
  const WordSet({required this.name, required this.words});

  final String name;
  final List<CapturedWord> words;

  int get due => words.where((w) => w.isDue).length;

  int get known => words.where((w) => w.state == WordState.known).length;
}

class SetsScreen extends StatefulWidget {
  const SetsScreen({super.key, this.loadWords});

  final Future<List<CapturedWord>> Function()? loadWords;

  @override
  State<SetsScreen> createState() => _SetsScreenState();
}

class _SetsScreenState extends State<SetsScreen> {
  List<WordSet>? _sets;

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
    final grouped = <String, List<CapturedWord>>{};
    for (final w in words) {
      grouped.putIfAbsent(w.bookTitle ?? 'Bez książki', () => []).add(w);
    }

    final sets = grouped.entries
        .map((e) => WordSet(name: e.key, words: e.value))
        .toList()
      ..sort((a, b) => b.words.length.compareTo(a.words.length));

    if (mounted) setState(() => _sets = sets);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final sets = _sets;

    return Scaffold(
      appBar: AppBar(title: const Text('Zestawy')),
      body: sets == null
          ? const Center(child: CircularProgressIndicator())
          : sets.isEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const EmptyArt(
                      asset: 'assets/icons/sets.png',
                      fallback: Icons.folder_copy_outlined,
                    ),
                    const SizedBox(height: 20),
                    const Text(
                      'Brak zestawów',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Każda książka, z której złapiesz słowa, staje się '
                      'osobnym zestawem.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: scheme.onSurfaceVariant,
                        height: 1.5,
                      ),
                    ),
                  ],
                ),
              ),
            )
          : ListView.separated(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
              itemCount: sets.length,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (context, i) => _SetCard(set: sets[i]),
            ),
    );
  }
}

class _SetCard extends StatelessWidget {
  const _SetCard({required this.set});

  final WordSet set;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final progress = set.words.isEmpty ? 0.0 : set.known / set.words.length;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              set.name,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w600,
                height: 1.25,
              ),
            ),
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(3),
              child: LinearProgressIndicator(
                value: progress,
                minHeight: 5,
                color: moss,
                backgroundColor: rule,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              '${set.words.length} słów · ${set.known} opanowanych'
              '${set.due > 0 ? ' · ${set.due} na dziś' : ''}',
              style: TextStyle(fontSize: 13, color: scheme.onSurfaceVariant),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    onPressed: set.due == 0
                        ? null
                        : () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => TypingReviewScreen(
                                title: set.name,
                                loadDue: () async =>
                                    set.words.where((w) => w.isDue).toList(),
                              ),
                            ),
                          ),
                    icon: const Icon(Icons.keyboard),
                    label: Text(
                      set.due == 0 ? 'Nic na dziś' : 'Powtórz ${set.due}',
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
