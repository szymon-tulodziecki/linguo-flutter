import 'package:flutter/material.dart';

import '../data/captured_word.dart';
import '../services/review_scheduler.dart';
import '../services/word_service.dart';
import '../theme/app_theme.dart';
import '../widgets/empty_art.dart';
import '../widgets/marked_word.dart';

class ReviewSessionScreen extends StatefulWidget {
  const ReviewSessionScreen({super.key, this.loadDue});

  final Future<List<CapturedWord>> Function()? loadDue;

  @override
  State<ReviewSessionScreen> createState() => _ReviewSessionScreenState();
}

class _ReviewSessionScreenState extends State<ReviewSessionScreen> {
  List<CapturedWord>? _queue;
  int _index = 0;
  bool _revealed = false;
  int _done = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final due = await (widget.loadDue ?? WordService.due)();
    if (mounted) setState(() => _queue = due);
  }

  Future<void> _answer(bool known) async {
    final queue = _queue!;
    await WordService.update(ReviewScheduler.grade(queue[_index], known));

    if (!mounted) return;

    if (_index + 1 >= queue.length) {
      Navigator.pop(context);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Powtórzone: ${_done + 1}.')));
      return;
    }

    setState(() {
      _index++;
      _done++;
      _revealed = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final queue = _queue;

    if (queue == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Powtórka')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    if (queue.isEmpty) return const _NothingDue();

    final card = queue[_index];

    return Scaffold(
      appBar: AppBar(
        title: Text('${_index + 1} z ${queue.length}'),
        leading: IconButton(
          icon: const Icon(Icons.close),
          tooltip: 'Zakończ sesję',
          onPressed: () => Navigator.pop(context),
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(4),
          child: LinearProgressIndicator(
            value: (_index + 1) / queue.length,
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
                      if (card.sentence.isNotEmpty)
                        Card(
                          child: Padding(
                            padding: const EdgeInsets.all(20),
                            child: Text.rich(
                              _sentenceSpan(context, card),
                              textAlign: TextAlign.center,
                            ),
                          ),
                        ),
                      const SizedBox(height: 32),
                      if (_revealed)
                        Text(
                          card.translation ?? 'bez tłumaczenia',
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

  TextSpan _sentenceSpan(BuildContext context, CapturedWord word) {
    final style = bookTextStyle(context).copyWith(fontSize: 16);
    final index = word.sentence.toLowerCase().indexOf(word.key);

    if (index < 0) return TextSpan(text: word.sentence, style: style);

    return TextSpan(
      children: [
        TextSpan(text: word.sentence.substring(0, index)),
        wordMarkSpan(
          word.sentence.substring(index, index + word.word.length),
          style: style,
          color: wordMarkColor(context),
        ),
        TextSpan(text: word.sentence.substring(index + word.word.length)),
      ],
      style: style,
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
              const EmptyArt(
                asset: 'assets/icons/icons8-tarot-cards-pulsar-gradient/icons8-tarot-cards-144.svg',
                fallback: Icons.check_circle_outline,
                size: 76,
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
