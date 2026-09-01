import 'package:flutter/material.dart';

import '../data/captured_word.dart';
import '../services/word_service.dart';
import '../utils/plural.dart';
import 'review_session_screen.dart';

class FlashcardsTab extends StatefulWidget {
  const FlashcardsTab({super.key, this.loadWords});

  final Future<List<CapturedWord>> Function()? loadWords;

  @override
  State<FlashcardsTab> createState() => _FlashcardsTabState();
}

class _FlashcardsTabState extends State<FlashcardsTab> {
  List<CapturedWord> _words = [];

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
  }

  int _count(WordState state) =>
      _words.where((w) => w.state == state).length;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final due = _words.where((w) => w.isDue).toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Fiszki')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          Card(
            color: scheme.primaryContainer,
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${due.length}',
                    style: TextStyle(
                      fontSize: 48,
                      fontWeight: FontWeight.w700,
                      height: 1,
                      color: scheme.onPrimaryContainer,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '${plural(due.length, 'słowo czeka', 'słowa czekają', 'słów czeka')}'
                    ' na powtórkę',
                    style: TextStyle(
                      fontSize: 16,
                      color: scheme.onPrimaryContainer,
                    ),
                  ),
                  const SizedBox(height: 20),
                  FilledButton.icon(
                    onPressed: due.isEmpty
                        ? null
                        : () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const ReviewSessionScreen(),
                            ),
                          ),
                    icon: Image.asset(
                      'assets/icons/icons8-restart-96.png',
                      width: 20,
                      height: 20,
                    ),
                    label: const Text('Zacznij sesję'),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),
          _StatRow(
            asset: 'assets/icons/icons8-goal-96.png',
            label: 'Nowe',
            value: _count(WordState.fresh),
          ),
          _StatRow(
            asset: 'assets/icons/icons8-graduation-cap-96.png',
            label: 'W nauce',
            value: _count(WordState.learning),
          ),
          _StatRow(
            asset: 'assets/icons/icons8-done-96.png',
            label: 'Opanowane',
            value: _count(WordState.known),
          ),
        ],
      ),
    );
  }
}

class _StatRow extends StatelessWidget {
  const _StatRow({
    required this.asset,
    required this.label,
    required this.value,
  });

  final String asset;
  final String label;
  final int value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Image.asset(asset, width: 30, height: 30),
          const SizedBox(width: 16),
          Expanded(child: Text(label, style: const TextStyle(fontSize: 16))),
          Text(
            '$value',
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }
}
