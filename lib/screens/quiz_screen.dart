import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../data/captured_word.dart';
import '../data/quiz_question.dart';
import '../data/review_mode.dart';
import '../data/session_summary.dart';
import '../services/review_scheduler.dart';
import '../theme/app_theme.dart';
import '../theme/eink_theme.dart';
import '../widgets/learning/answer_verdict.dart';
import '../widgets/learning/quiz_prompt.dart';
import '../widgets/learning/session_summary_view.dart';
import '../app/study_scope.dart';
import '../services/study.dart';

class QuizScreen extends StatefulWidget {
  const QuizScreen({
    super.key,
    required this.words,
    this.others = const [],
    this.saveReview,
    this.title,
    this.fromSets = false,
    this.scheduled = true,
  });
  final List<CapturedWord> words;
  final List<CapturedWord> others;
  final Future<void> Function(CapturedWord)? saveReview;
  final String? title;
  final bool fromSets;
  final bool scheduled;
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
  late final List<CapturedWord> _choices = {
    for (final word in [...widget.others, ...widget.words])
      if (word.hasTranslation) word.identity: word,
  }.values.toList();
  late List<CapturedWord> _words =
      widget.words.where((word) => word.hasTranslation).toList()
        ..shuffle(_random);
  late final bool _inContext = _study.preferences.quizInContext;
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
    final correct = _answer == _words[_index].word;
    try {
      final graded = await _saveAnswer(_words[_index], correct);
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

  Future<CapturedWord> _saveAnswer(CapturedWord word, bool correct) async {
    if (!widget.scheduled) {
      await _study.words.savePractice(word, ReviewMode.quiz, correct: correct);
      return word;
    }
    final graded = ReviewScheduler.grade(word, correct);
    await (widget.saveReview ?? _saveQuizReview)(graded);
    return graded;
  }

  Future<void> _saveQuizReview(CapturedWord graded) =>
      _study.words.saveReview(graded, ReviewMode.quiz);

  void _practiseAgain(List<CapturedWord> words) => setState(() {
    _words = [...words]..shuffle(_random);
    _answers.clear();
    _summary = null;
    _index = 0;
    _answer = null;
    _prepare();
  });

  String get _title {
    if (_summary != null) return widget.title ?? 'Quick quiz';
    final position = _words.isEmpty ? 0 : _index + 1;
    return 'Quick quiz · $position / ${_words.length}';
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(_title)),
    body: _body(context),
  );

  Widget _body(BuildContext context) {
    final summary = _summary;
    if (summary != null) {
      return SessionSummaryView(
        summary: summary,
        fromSets: widget.fromSets,
        onPractiseAgain: () => _practiseAgain(summary.practiseAgain),
      );
    }
    if (_words.isEmpty) {
      return const Center(child: Text('Add translations to start a quiz.'));
    }
    final word = _words[_index];
    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          LinearProgressIndicator(value: _index / _words.length),
          const SizedBox(height: 16),
          QuizPrompt(
            word: word,
            inContext: _inContext,
            answered: _answer != null,
          ),
          const SizedBox(height: 18),
          Text(
            quizSentence(word, inContext: _inContext) == null
                ? 'Choose the word'
                : 'Which word fits here?',
          ),
          const SizedBox(height: 8),
          if (_options.length < 2)
            const Text(
              'Add another translated word in this language pair to unlock the quiz.',
            )
          else ...[
            for (final option in _options) _option(context, option),
            if (_answer != null) ..._result(word),
          ],
        ],
      ),
    );
  }

  bool? _verdictOf(String option) {
    if (_answer == null) return null;
    if (option == _words[_index].word) return true;
    return option == _answer ? false : null;
  }

  Widget _option(BuildContext context, String option) {
    final verdict = _verdictOf(option);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: OutlinedButton.icon(
        style: OutlinedButton.styleFrom(
          alignment: AlignmentDirectional.centerStart,
          disabledForegroundColor: paperInk(context, ink),
          backgroundColor: isEink(context) ? Colors.white : glassFill,
          side: verdict == null
              ? null
              : BorderSide(color: answerAccent(context, verdict), width: 2),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        onPressed: _answer != null
            ? null
            : () => setState(() => _answer = option),
        icon: verdict == null
            ? const Icon(Icons.radio_button_unchecked)
            : AnswerMark(
                correct: verdict,
                size: 24,
                semanticLabel: verdict ? 'Correct answer' : 'Your answer',
              ),
        label: Text(option),
      ),
    );
  }

  List<Widget> _result(CapturedWord word) => [
    const SizedBox(height: 8),
    Center(
      child: Semantics(
        liveRegion: true,
        child: Column(
          spacing: 6,
          children: [
            AnswerVerdict(
              correct: _answer == word.word,
              label: _answer == word.word ? 'Correct' : 'Incorrect answer',
              word: word,
            ),
            if (_answer != word.word)
              Text('Answer: ${word.word}', textAlign: TextAlign.center),
          ],
        ),
      ),
    ),
    const SizedBox(height: 20),
    FilledButton(
      onPressed: _busy ? null : _next,
      child: Text(_busy ? 'Saving…' : 'Next'),
    ),
  ];
}
