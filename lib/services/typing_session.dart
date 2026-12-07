import '../data/captured_word.dart';
import '../utils/word_text.dart';
import 'review_scheduler.dart';

/// Misses go behind the remaining words; only correct answers leave the queue.
/// This mastery queue is independent of FSRS's next-review date.
class TypingSession {
  TypingSession(
    Iterable<CapturedWord> words, {
    required this.save,
    DateTime Function()? clock,
    this.requireCorrection = false,
  }) : _clock = clock ?? DateTime.now,
       _queue = {
         for (final w in words.where((w) => w.hasTranslation)) w.identity: w,
       }.values.toList() {
    total = _queue.length;
  }

  final Future<void> Function(CapturedWord) save;
  final bool requireCorrection;
  bool correctionCopied = false;
  String lastAttempt = '';
  final DateTime Function() _clock;
  final List<CapturedWord> _queue;
  late final int total;
  int completed = 0;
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
      final matches = !unknown && WordText.normalize(input) == current!.key;
      final graded = ReviewScheduler.grade(current!, matches, at: _clock());
      // Keep the current question intact if persistence fails.
      await save(graded);
      _queue[0] = graded;
      correct = matches;
      lastAttempt = input.trim();
      correctionCopied = false;
      if (!matches) mistakes++;
    } finally {
      saving = false;
    }
  }

  void next() {
    if (saving || correct == null) return;
    if (correct == false && requireCorrection && !correctionCopied) return;
    final reviewed = _queue.removeAt(0);
    if (correct!) {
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
