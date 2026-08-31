import 'package:flutter/material.dart';

import '../data/placeholder_content.dart';
import '../theme/app_theme.dart';
import '../widgets/marked_word.dart';

class DictionaryTab extends StatefulWidget {
  const DictionaryTab({super.key});

  @override
  State<DictionaryTab> createState() => _DictionaryTabState();
}

class _DictionaryTabState extends State<DictionaryTab> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final words = capturedWords
        .where(
          (w) =>
              w.word.toLowerCase().contains(_query.toLowerCase()) ||
              w.translation.toLowerCase().contains(_query.toLowerCase()),
        )
        .toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Słownik')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
            child: SearchBar(
              hintText: 'Szukaj słowa',
              leading: const Icon(Icons.search),
              elevation: const WidgetStatePropertyAll(0),
              onChanged: (v) => setState(() => _query = v),
            ),
          ),
          Expanded(
            child: words.isEmpty
                ? const Center(child: Text('Nic nie pasuje.'))
                : ListView.separated(
                    padding: const EdgeInsets.only(bottom: 24),
                    itemCount: words.length,
                    separatorBuilder: (_, _) => const Divider(height: 1),
                    itemBuilder: (context, i) =>
                        _WordTile(word: words[i]),
                  ),
          ),
        ],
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

    final due = switch (word.dueInDays) {
      null => '',
      0 => 'dziś',
      1 => 'jutro',
      final d => 'za $d dni',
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
        style: const TextStyle(
          fontFamily: bookFont,
          fontSize: 18,
          fontWeight: FontWeight.w600,
        ),
      ),
      subtitle: Text(word.translation),
      trailing: Text(
        due,
        style: TextStyle(fontSize: 13, color: scheme.onSurfaceVariant),
      ),
      onTap: () => _showContext(context, word),
    );
  }

  void _showContext(BuildContext context, CapturedWord word) {
    final scheme = Theme.of(context).colorScheme;
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      builder: (context) => Padding(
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
                const SizedBox(width: 10),
                Text(
                  word.partOfSpeech,
                  style: TextStyle(color: scheme.onSurfaceVariant),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              word.translation,
              style: TextStyle(fontSize: 17, color: scheme.primary),
            ),
            const SizedBox(height: 20),
            Text(
              'W książce',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.6,
                color: scheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 8),
            Text.rich(
              TextSpan(
                children: [
                  TextSpan(text: word.sentenceBefore),
                  wordMarkSpan(
                    word.word,
                    style: bookTextStyle(context).copyWith(fontSize: 16),
                    color: wordMarkColor(context),
                  ),
                  TextSpan(text: word.sentenceAfter),
                ],
              ),
              style: bookTextStyle(context).copyWith(fontSize: 16),
            ),
          ],
        ),
      ),
    );
  }
}
