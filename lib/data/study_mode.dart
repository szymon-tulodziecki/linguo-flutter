import 'answer_alphabet.dart';
import 'captured_word.dart';
import 'quiz_question.dart';

bool knewItCounts(CapturedWord word, List<CapturedWord> all) =>
    !canBeTyped(word) && !quizFits([word], others: all);

enum StudyMode {
  typing('Typing'),
  flashcards('Flashcards'),
  quiz('Quiz');

  const StudyMode(this.label);
  final String label;

  List<CapturedWord> asks(Iterable<CapturedWord> words) => [
    for (final word in words)
      if (word.hasTranslation && (this != typing || canBeTyped(word))) word,
  ];

  String? whyUnavailable(List<CapturedWord> words, List<CapturedWord> all) =>
      switch (this) {
        quiz when !quizFits(words, others: extraQuizChoices(words, all)) =>
          'Needs two different translations',
        typing when words.isNotEmpty && asks(words).isEmpty =>
          'Needs another keyboard',
        _ => null,
      };

  static StudyMode forPlan(List<CapturedWord> words, List<CapturedWord> all) {
    final ready = words.where((word) => word.hasTranslation).toList();
    return [
      quiz,
      typing,
      flashcards,
    ].firstWhere((mode) => mode.whyUnavailable(ready, all) == null);
  }
}
