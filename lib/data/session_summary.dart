import '../utils/plural.dart';
import 'captured_word.dart';

class AnswerRecord {
  const AnswerRecord({
    required this.word,
    this.wrongAnswers = const [],
    this.unknown = false,
  });

  final CapturedWord word;
  final List<String> wrongAnswers;
  final bool unknown;

  bool get missed => unknown || wrongAnswers.isNotEmpty;

  AnswerRecord graded(CapturedWord word, {String? wrong, bool? unknown}) =>
      AnswerRecord(
        word: word,
        wrongAnswers: [...wrongAnswers, ?wrong],
        unknown: unknown ?? this.unknown,
      );
}

class MissedWord {
  const MissedWord({
    required this.prompt,
    required this.answer,
    this.given = const [],
  });

  final String prompt;
  final String answer;
  final List<String> given;
}

class SessionSummary {
  const SessionSummary({
    required this.correct,
    required this.total,
    required this.headline,
    required this.stats,
    required this.missed,
    required this.practiseAgain,
    this.unchecked = 0,
  });

  factory SessionSummary.typing(Iterable<AnswerRecord> answers) {
    final records = answers.toList();
    final missed = records.where((record) => record.missed).toList();
    final unknown = records.where((record) => record.unknown).length;
    return SessionSummary(
      correct: records.length - missed.length,
      total: records.length,
      headline:
          '${records.length - missed.length} / ${records.length} first try',
      stats: [
        ('first try', records.length - missed.length),
        ('after a correction', missed.length - unknown),
        ('didn’t know', unknown),
      ],
      missed: [
        for (final record in missed)
          MissedWord(
            prompt: record.word.translation!,
            answer: record.word.word,
            given: record.wrongAnswers,
          ),
      ],
      practiseAgain: [for (final record in missed) record.word],
    );
  }

  factory SessionSummary.quiz(Iterable<AnswerRecord> answers) {
    final records = answers.toList();
    final missed = records.where((record) => record.missed).toList();
    final correct = records.length - missed.length;
    return SessionSummary(
      correct: correct,
      total: records.length,
      headline: '$correct / ${records.length} correct',
      stats: [('correct', correct), ('wrong', missed.length)],
      missed: [
        for (final record in missed)
          MissedWord(
            prompt: record.word.translation!,
            answer: record.word.word,
            given: record.wrongAnswers,
          ),
      ],
      practiseAgain: [for (final record in missed) record.word],
    );
  }

  factory SessionSummary.flashcards(
    List<CapturedWord> cards,
    Map<int, bool> knew,
  ) {
    final unknown = [
      for (final index in knew.keys.toList()..sort())
        if (!knew[index]!) cards[index],
    ];
    final known = knew.length - unknown.length;
    return SessionSummary(
      correct: known,
      total: cards.length,
      unchecked: cards.length - knew.length,
      headline: '$known / ${cards.length} known',
      stats: [
        ('knew it', known),
        ('didn’t know', unknown.length),
        if (knew.length < cards.length)
          ('not checked', cards.length - knew.length),
      ],
      missed: [
        for (final word in unknown)
          MissedWord(prompt: word.word, answer: word.translation!),
      ],
      practiseAgain: unknown,
    );
  }

  final int correct;
  final int total;
  final int unchecked;
  final String headline;
  final List<(String, int)> stats;

  double get score => total == 0 ? 0 : correct / total;

  String get verdict {
    if (unchecked == total) return 'Nothing was checked this time.';
    if (unchecked > 0) {
      return '${counted(unchecked, 'card')} still to check in this set.';
    }
    if (score >= .9) return 'Beautifully done. These words are yours.';
    if (score >= .6) return 'Good progress. A few need another pass.';
    return 'These words need another pass. That is how they stick.';
  }

  final List<MissedWord> missed;
  final List<CapturedWord> practiseAgain;
}
