import 'package:flutter/material.dart';

import '../data/captured_word.dart';
import '../services/word_service.dart';
import '../theme/app_theme.dart';
import '../utils/plural.dart';
import '../widgets/playful.dart';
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

  int _count(WordState state) => _words.where((w) => w.state == state).length;

  @override
  Widget build(BuildContext context) {
    final due = _words.where((w) => w.isDue).toList();

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(title: const Text('Fiszki')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          Glass(
            tint: coral,
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${due.length}',
                  style: const TextStyle(
                    fontSize: 52,
                    fontWeight: FontWeight.w800,
                    height: 1,
                    color: coral,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  '${plural(due.length, 'słowo czeka', 'słowa czekają', 'słów czeka')}'
                  ' na powtórkę',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: ink,
                  ),
                ),
                const SizedBox(height: 20),
                ChunkyButton(
                  label: 'Zacznij sesję',
                  icon: Icons.play_arrow,
                  onPressed: due.isEmpty
                      ? null
                      : () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const ReviewSessionScreen(),
                          ),
                        ),
                ),
              ],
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
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Icon(
            icon,
            size: 24,
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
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
