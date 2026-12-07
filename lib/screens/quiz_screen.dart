import 'dart:math';

import 'package:flutter/material.dart';

import '../data/captured_word.dart';
import '../services/review_scheduler.dart';
import '../services/word_service.dart';
import '../theme/app_theme.dart';
import '../theme/eink_theme.dart';
import '../widgets/language_pair.dart';

class QuizScreen extends StatefulWidget {
  const QuizScreen({super.key, required this.words});
  final List<CapturedWord> words;
  @override
  State<QuizScreen> createState() => _QuizScreenState();
}

class _QuizScreenState extends State<QuizScreen> {
  final _random = Random();
  int _index = 0;
  int _score = 0;
  String? _answer;
  bool _busy = false;
  late final List<CapturedWord> _words =
      widget.words.where((w) => w.hasTranslation).toList()..shuffle(_random);
  List<String> _options = [];

  @override
  void initState() {
    super.initState();
    _prepare();
  }

  void _prepare() {
    if (_words.isEmpty) return;
    final card = _words[_index];
    final alternatives =
        _words
            .where(
              (w) =>
                  w.sourceLanguage == card.sourceLanguage &&
                  w.targetLanguage == card.targetLanguage,
            )
            .map((w) => w.translation!.trim())
            .toSet()
            .where((t) => t != card.translation!.trim())
            .toList()
          ..shuffle(_random);
    _options = [card.translation!.trim(), ...alternatives.take(3)]
      ..shuffle(_random);
  }

  Future<void> _next() async {
    if (_busy || _answer == null) return;
    setState(() => _busy = true);
    final correct = _answer == _words[_index].translation!.trim();
    try {
      await WordService.saveReview(
        ReviewScheduler.grade(_words[_index], correct),
      );
      if (!mounted) return;
      if (correct) _score++;
      if (_index + 1 == _words.length) {
        final messenger = ScaffoldMessenger.of(context);
        Navigator.pop(context);
        messenger.showSnackBar(
          SnackBar(
            content: Text('Quiz complete · $_score / ${_words.length} correct'),
          ),
        );
        return;
      }
      setState(() {
        _index++;
        _answer = null;
        _busy = false;
        _prepare();
      });
    } catch (_) {
      if (mounted) {
        setState(() => _busy = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not save. Try again.')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(
        'Quick quiz · ${_words.isEmpty ? 0 : _index + 1} / ${_words.length}',
      ),
    ),
    body: _words.isEmpty
        ? const Center(child: Text('Add translations to start a quiz.'))
        : SafeArea(
            child: ListView(
              padding: const EdgeInsets.all(24),
              children: [
                LinearProgressIndicator(value: _index / _words.length),
                const SizedBox(height: 16),
                Material(
                  color: isEink(context) ? Colors.white : glassFill,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                    side: BorderSide(color: paperInk(context, rule)),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        LanguagePair(
                          source: _words[_index].sourceLanguage,
                          target: _words[_index].targetLanguage,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          _words[_index].word,
                          style: TextStyle(
                            fontFamily: bookFont,
                            fontSize: 32,
                            color: paperInk(context, ink),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                const Text('Choose the translation'),
                const SizedBox(height: 8),
                if (_options.length < 2)
                  const Text(
                    'Add another translated word in this language pair to unlock the quiz.',
                  )
                else ...[
                  for (final option in _options)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          alignment: AlignmentDirectional.centerStart,
                          disabledForegroundColor: paperInk(context, ink),
                          backgroundColor: isEink(context)
                              ? Colors.white
                              : glassFill,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        onPressed: _answer != null
                            ? null
                            : () => setState(() => _answer = option),
                        icon: Icon(
                          _answer != null &&
                                  option == _words[_index].translation!.trim()
                              ? Icons.check_circle_outline
                              : option == _answer
                              ? Icons.cancel_outlined
                              : Icons.radio_button_unchecked,
                        ),
                        label: Text(option),
                      ),
                    ),
                  if (_answer != null) ...[
                    Text(
                      _answer == _words[_index].translation!.trim()
                          ? 'Correct!'
                          : 'Answer: ${_words[_index].translation}',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 20),
                    FilledButton(
                      onPressed: _busy ? null : _next,
                      child: Text(_busy ? 'Saving…' : 'Next'),
                    ),
                  ],
                ],
              ],
            ),
          ),
  );
}
