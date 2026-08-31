import 'package:flutter/material.dart';

import '../data/placeholder_content.dart';
import '../theme/app_theme.dart';
import '../widgets/marked_word.dart';

class ReviewSessionScreen extends StatefulWidget {
  const ReviewSessionScreen({super.key});

  @override
  State<ReviewSessionScreen> createState() => _ReviewSessionScreenState();
}

class _ReviewSessionScreenState extends State<ReviewSessionScreen> {
  final _queue = wordsDueToday;
  int _index = 0;
  bool _revealed = false;

  void _answer(bool known) {
    if (_index + 1 >= _queue.length) {
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Sesja skończona.')),
      );
      return;
    }
    setState(() {
      _index++;
      _revealed = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    if (_queue.isEmpty) return const _NothingDue();

    final card = _queue[_index];

    return Scaffold(
      appBar: AppBar(
        title: Text('${_index + 1} z ${_queue.length}'),
        leading: IconButton(
          icon: const Icon(Icons.close),
          tooltip: 'Zakończ sesję',
          onPressed: () => Navigator.pop(context),
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(4),
          child: LinearProgressIndicator(
            value: (_index + 1) / _queue.length,
            minHeight: 4,
          ),
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
        child: Column(
          children: [
            Expanded(
              child: Center(
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        card.word,
                        style: TextStyle(
                          fontFamily: bookFont,
                          fontSize: 40,
                          fontWeight: FontWeight.w600,
                          color: scheme.onSurface,
                        ),
                      ),
                      const SizedBox(height: 32),
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(20),
                          child: Text.rich(
                            TextSpan(
                              children: [
                                TextSpan(text: card.sentenceBefore),
                                wordMarkSpan(
                                  card.word,
                                  style: bookTextStyle(context)
                                      .copyWith(fontSize: 16),
                                  color: wordMarkColor(context),
                                ),
                                TextSpan(text: card.sentenceAfter),
                              ],
                            ),
                            style:
                                bookTextStyle(context).copyWith(fontSize: 16),
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ),
                      const SizedBox(height: 32),
                      if (_revealed)
                        Text(
                          card.translation,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 20,
                            color: scheme.primary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
            if (!_revealed)
              FilledButton(
                onPressed: () => setState(() => _revealed = true),
                child: const Text('Pokaż tłumaczenie'),
              )
            else
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(0, 52),
                      ),
                      onPressed: () => _answer(false),
                      child: const Text('Nie wiem'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton(
                      onPressed: () => _answer(true),
                      child: const Text('Wiem'),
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

class _NothingDue extends StatelessWidget {
  const _NothingDue();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Powtórka')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.check_circle_outline,
                size: 56,
                color: scheme.onSurfaceVariant,
              ),
              const SizedBox(height: 20),
              const Text(
                'Nic na dziś',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 8),
              Text(
                'Wszystkie słowa są powtórzone. Wróć po nowe podczas czytania.',
                textAlign: TextAlign.center,
                style: TextStyle(color: scheme.onSurfaceVariant, height: 1.5),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
