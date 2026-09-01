import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/captured_word.dart';
import '../services/review_scheduler.dart';
import '../services/word_service.dart';
import '../theme/app_theme.dart';
import '../widgets/empty_art.dart';

class TypingReviewScreen extends StatefulWidget {
  const TypingReviewScreen({super.key, this.loadDue, this.title});

  final Future<List<CapturedWord>> Function()? loadDue;
  final String? title;

  @override
  State<TypingReviewScreen> createState() => _TypingReviewScreenState();
}

class _TypingReviewScreenState extends State<TypingReviewScreen> {
  final _input = TextEditingController();
  final _focus = FocusNode();

  List<CapturedWord>? _queue;
  int _index = 0;
  bool? _correct;
  int _right = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _input.dispose();
    _focus.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final due = await (widget.loadDue ?? WordService.due)();
    if (mounted) setState(() => _queue = due);
  }

  void _check() {
    if (_correct != null) return;
    final card = _queue![_index];
    final typed = _input.text.trim().toLowerCase();
    if (typed.isEmpty) return;

    final ok = typed == card.key;
    setState(() {
      _correct = ok;
      if (ok) _right++;
    });
    HapticFeedback.lightImpact();
  }

  Future<void> _next() async {
    final queue = _queue!;
    await WordService.update(
      ReviewScheduler.grade(queue[_index], _correct ?? false),
    );
    if (!mounted) return;

    if (_index + 1 >= queue.length) {
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Trafione $_right z ${queue.length}.')),
      );
      return;
    }

    setState(() {
      _index++;
      _correct = null;
      _input.clear();
    });
    _focus.requestFocus();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final queue = _queue;

    if (queue == null) {
      return Scaffold(
        appBar: AppBar(title: Text(widget.title ?? 'Wpisywanie')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    if (queue.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: Text(widget.title ?? 'Wpisywanie')),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const EmptyArt(
                  asset: 'assets/icons/icons8-keyboard-pulsar-gradient/icons8-keyboard-144.svg',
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
                  'Złap nowe słowa podczas czytania.',
                  style: TextStyle(color: scheme.onSurfaceVariant),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final card = queue[_index];

    return Scaffold(
      appBar: AppBar(
        title: Text('${_index + 1} z ${queue.length}'),
        leading: IconButton(
          icon: const Icon(Icons.close),
          tooltip: 'Zakończ',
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
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'JAK TO BĘDZIE PO ANGIELSKU?',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.8,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      card.translation ?? 'bez tłumaczenia',
                      style: const TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.w600,
                        height: 1.25,
                      ),
                    ),
                    if (card.sentence.isNotEmpty) ...[
                      const SizedBox(height: 20),
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(18),
                          child: Text(
                            _blanked(card),
                            style: bookTextStyle(context)
                                .copyWith(fontSize: 16),
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 24),
                    TextField(
                      controller: _input,
                      focusNode: _focus,
                      autofocus: true,
                      enabled: _correct == null,
                      textInputAction: TextInputAction.done,
                      autocorrect: false,
                      enableSuggestions: false,
                      onSubmitted: (_) => _correct == null ? _check() : _next(),
                      style: TextStyle(
                        fontFamily: bookFont,
                        fontSize: 22,
                        color: _correct == null
                            ? scheme.onSurface
                            : (_correct! ? moss : rubric),
                      ),
                      decoration: InputDecoration(
                        hintText: 'wpisz słowo',
                        border: const OutlineInputBorder(),
                        suffixIcon: _correct == null
                            ? null
                            : Icon(
                                _correct! ? Icons.check : Icons.close,
                                color: _correct! ? moss : rubric,
                              ),
                      ),
                    ),
                    if (_correct == false) ...[
                      const SizedBox(height: 14),
                      Text(
                        'Poprawnie: ${card.word}',
                        style: TextStyle(
                          fontFamily: bookFont,
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                          color: rubric,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            FilledButton(
              onPressed: _correct == null ? _check : _next,
              child: Text(_correct == null ? 'Sprawdź' : 'Dalej'),
            ),
          ],
        ),
      ),
    );
  }

  String _blanked(CapturedWord card) {
    final index = card.sentence.toLowerCase().indexOf(card.key);
    if (index < 0) return card.sentence;
    return card.sentence.replaceRange(
      index,
      index + card.word.length,
      '_' * card.word.length,
    );
  }
}
