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
    required this.reviewed,
    required this.practiseAgain,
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
      reviewed: [for (final record in records) record.word],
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
      reviewed: [for (final record in records) record.word],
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
      reviewed: const [],
      practiseAgain: unknown,
    );
  }

  final int correct;
  final int total;
  final String headline;
  final List<(String, int)> stats;

  double get score => total == 0 ? 0 : correct / total;

  String get verdict {
    if (total == 0) return 'Nothing was checked this time.';
    if (score >= .9) return 'Beautifully done. These words are yours.';
    if (score >= .6) return 'Good progress. A few need another pass.';
    return 'These words need another pass. That is how they stick.';
  }

  final List<MissedWord> missed;
  final List<CapturedWord> reviewed;
  final List<CapturedWord> practiseAgain;

  String? nextReviews(DateTime now) {
    if (reviewed.isEmpty) return null;
    final today = DateTime.utc(now.year, now.month, now.day);
    final counts = <int, int>{};
    for (final word in reviewed) {
      final due = word.due.toLocal();
      final days = DateTime.utc(
        due.year,
        due.month,
        due.day,
      ).difference(today).inDays.clamp(0, 100000);
      counts[days] = (counts[days] ?? 0) + 1;
    }
    final days = counts.keys.toList()..sort();
    return [
      for (final day in days.take(3))
        '${_words(counts[day]!)} ${switch (day) {
          0 => 'today',
          1 => 'tomorrow',
          _ => 'in $day days',
        }}',
      if (days.length > 3)
        '${_words(days.skip(3).fold(0, (sum, day) => sum + counts[day]!))} later',
    ].join(' · ');
  }

  static String _words(int count) => counted(count, 'word');
}
