import 'package:flutter/material.dart';

import '../data/placeholder_content.dart';
import '../utils/plural.dart';
import 'review_session_screen.dart';

class FlashcardsTab extends StatelessWidget {
  const FlashcardsTab({super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final due = wordsDueToday;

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
            value: capturedWords.where((w) => w.state == WordState.fresh).length,
          ),
          _StatRow(
            icon: Icons.trending_up,
            label: 'W nauce',
            value:
                capturedWords.where((w) => w.state == WordState.learning).length,
          ),
          _StatRow(
            icon: Icons.check_circle_outline,
            label: 'Opanowane',
            value: capturedWords.where((w) => w.state == WordState.known).length,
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
