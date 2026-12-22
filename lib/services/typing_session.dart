import '../data/captured_word.dart';
import '../data/session_summary.dart';
import '../utils/word_text.dart';
import 'review_scheduler.dart';

typedef SavePractice = Future<void> Function(
  CapturedWord word, {
  required bool correct,
});

class TypingSession {
  TypingSession(
    Iterable<CapturedWord> words, {
    required this.save,
    this.practise,
    DateTime Function()? clock,
    this.requireCorrection = false,
  }) : _clock = clock ?? DateTime.now,
       _queue = {
         for (final w in words.where((w) => w.hasTranslation)) w.identity: w,
       }.values.toList() {
    total = _queue.length;
    for (final word in _queue) {
      _answers[word.identity] = AnswerRecord(word: word);
    }
  }

  final Future<void> Function(CapturedWord) save;
  final SavePractice? practise;
  final bool requireCorrection;
  bool correctionCopied = false;
  String lastAttempt = '';
  final DateTime Function() _clock;
  final List<CapturedWord> _queue;
  late final int total;
  int completed = 0;
  final _answers = <String, AnswerRecord>{};
  SessionSummary get summary => SessionSummary.typing(_answers.values);
  int mistakes = 0;
  bool saving = false;
  bool? correct;
  CapturedWord? get current => _queue.isEmpty ? null : _queue.first;
  bool get finished => total > 0 && _queue.isEmpty;

  Future<void> submit(String input, {bool unknown = false}) async {
    if (saving ||
        correct != null ||
        current == null ||
        (!unknown && input.trim().isEmpty)) {
      return;
    }
    saving = true;
    try {
      final matches = !unknown && _isAnswer(WordText.normalize(input));
      final graded = await _answered(current!, matches);
      _queue[0] = graded;
      _answers[graded.identity] = _answers[graded.identity]!.graded(
        graded,
        wrong: matches || unknown ? null : input.trim(),
        unknown: unknown ? true : null,
      );
      correct = matches;
      lastAttempt = input.trim();
      correctionCopied = false;
      if (!matches) mistakes++;
    } finally {
      saving = false;
    }
  }

  Future<CapturedWord> _answered(CapturedWord word, bool matches) async {
    final practise = this.practise;
    if (practise != null) {
      await practise(word, correct: matches);
      return word;
    }
    final graded = ReviewScheduler.grade(word, matches, at: _clock());
    await save(graded);
    return graded;
  }

  bool _isAnswer(String input) {
    final word = current!;
    if (input == word.key) return true;
    final lemma = word.lemma;
    return lemma != null && input == WordText.normalize(lemma);
  }

  void next() {
    if (saving || correct == null) return;
    if (correct == false && requireCorrection && !correctionCopied) return;
    final reviewed = _queue.removeAt(0);
    if (correct! || correctionCopied) {
      completed++;
    } else {
      _queue.add(reviewed);
    }
    correct = null;
  }

  bool copyCorrection(String input) {
    if (correct != false) return false;
    correctionCopied = WordText.normalize(input) == current!.key;
    return correctionCopied;
  }
}
