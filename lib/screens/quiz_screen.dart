import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../data/captured_word.dart';
import '../data/quiz_question.dart';
import '../data/session_summary.dart';
import '../services/review_scheduler.dart';
import '../theme/app_theme.dart';
import '../theme/eink_theme.dart';
import '../widgets/learning/quiz_prompt.dart';
import '../widgets/learning/session_summary_view.dart';
import '../app/study_scope.dart';
import '../services/study.dart';

class QuizScreen extends StatefulWidget {
  const QuizScreen({
    super.key,
    required this.words,
    this.saveReview,
    this.title,
    this.fromSets = false,
  });
  final List<CapturedWord> words;
  final Future<void> Function(CapturedWord)? saveReview;
  final String? title;
  final bool fromSets;
  @override
  State<QuizScreen> createState() => _QuizScreenState();
}

class _QuizScreenState extends State<QuizScreen> {
  late final Study _study = StudyScope.of(context);
  final _random = Random();
  int _index = 0;
  final _answers = <AnswerRecord>[];
  SessionSummary? _summary;
  String? _answer;
  bool _busy = false;
  late final _choices = widget.words.where((w) => w.hasTranslation).toList();
  late List<CapturedWord> _words = [..._choices]..shuffle(_random);
  late final _inContext = _study.preferences.quizInContext;
  List<String> _options = [];

  @override
  void initState() {
    super.initState();
    _prepare();
  }

  void _prepare() {
    if (_words.isEmpty) return;
    final card = _words[_index];
    _options = quizOptions(card, _choices, _random);
  }

  Future<void> _next() async {
    if (_busy || _answer == null) return;
    setState(() => _busy = true);
    final correct = _answer == _words[_index].translation!.trim();
    try {
      final graded = ReviewScheduler.grade(_words[_index], correct);
      await (widget.saveReview ?? _study.words.saveReview)(graded);
      if (!mounted) return;
      _answers.add(
        AnswerRecord(word: graded, wrongAnswers: [if (!correct) _answer!]),
      );
      if (_index + 1 == _words.length) {
        setState(() {
          _busy = false;
          _summary = SessionSummary.quiz(_answers);
        });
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

  void _practiseAgain(List<CapturedWord> words) => setState(() {
    _words = [...words]..shuffle(_random);
    _answers.clear();
    _summary = null;
    _index = 0;
    _answer = null;
    _prepare();
  });

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(
        _summary != null
            ? widget.title ?? 'Quick quiz'
            : 'Quick quiz · ${_words.isEmpty ? 0 : _index + 1} / ${_words.length}',
      ),
    ),
    body: _summary != null
        ? SessionSummaryView(
            summary: _summary!,
            fromSets: widget.fromSets,
            onPractiseAgain: () => _practiseAgain(_summary!.practiseAgain),
          )
        : _words.isEmpty
        ? const Center(child: Text('Add translations to start a quiz.'))
        : SafeArea(
            child: ListView(
              padding: const EdgeInsets.all(24),
              children: [
                LinearProgressIndicator(value: _index / _words.length),
                const SizedBox(height: 16),
                QuizPrompt(word: _words[_index], inContext: _inContext),
                const SizedBox(height: 18),
                Text(
                  !_inContext || _words[_index].studySentence == null
                      ? 'Choose the translation'
                      : 'What does it mean here?',
                ),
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
