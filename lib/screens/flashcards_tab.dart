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
                    icon: const Icon(Icons.play_arrow),
                    label: const Text('Zacznij sesję'),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),
          _StatRow(
            icon: Icons.fiber_new_outlined,
            label: 'Nowe',
            value: _count(WordState.fresh),
          ),
          _StatRow(
            icon: Icons.trending_up,
            label: 'W nauce',
            value: _count(WordState.learning),
          ),
          _StatRow(
            icon: Icons.check_circle_outline,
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
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final int value;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Icon(icon, size: 22, color: scheme.onSurfaceVariant),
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
