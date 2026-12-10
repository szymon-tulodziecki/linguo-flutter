import '../utils/sentence_text.dart';
import '../utils/word_text.dart';
import 'captured_word.dart';

final _marked = RegExp(r'\*([^*]+)\*');
final _part = RegExp(r'[\p{L}\p{M}\p{N}]+', unicode: true);
const _shortestStem = 3;
const _longestEnding = 3;

String? typingSentence(CapturedWord word, {int? maxLength}) {
  final sentence = word.studySentence?.replaceAll('*', '');
  if (sentence == null || word.translation == null) return null;
  final hidden = _hiddenIn(word, sentence);
  if (hidden == null) return null;
  final shown = maxLength == null
      ? sentence
      : excerptAround(sentence, word.word, maxLength);
  final buffer = StringBuffer();
  var end = 0;
  for (final match in _answersIn(word, shown)) {
    buffer
      ..write(shown.substring(end, match.$1))
      ..write('*$hidden*');
    end = match.$2;
  }
  return '$buffer${shown.substring(end)}';
}

String? _hiddenIn(CapturedWord word, String sentence) {
  if (occurrencesOf(word.word, sentence).isEmpty) return null;
  final answers = _answersIn(word, sentence);
  final stems = _answersOf(word).where((stem) => stem.length >= _shortestStem);
  final revealed = _part
      .allMatches(sentence)
      .where(
        (part) => !answers.any(
          (answer) => part.start < answer.$2 && part.end > answer.$1,
        ),
      )
      .map((part) => WordText.normalize(part.group(0)!))
      .any(
        (part) => stems.any(
          (stem) =>
              part.startsWith(stem) &&
              part.length <= stem.length + _longestEnding,
        ),
      );
  return revealed ? null : _formInSentence(word);
}

Set<String> _answersOf(CapturedWord word) => {
  word.key,
  if (word.lemma case final lemma?) WordText.normalize(lemma),
};

List<(int, int)> _answersIn(CapturedWord word, String sentence) {
  final whole = [
    for (final answer in _answersOf(word))
      for (final match in occurrencesOf(answer, sentence))
        (match.start, match.end),
  ];
  final answers = _answersOf(word);
  final found = {
    ...whole,
    for (final part in _part.allMatches(sentence))
      if (answers.contains(WordText.normalize(part.group(0)!)) &&
          !whole.any((span) => part.start < span.$2 && part.end > span.$1))
        (part.start, part.end),
  };
  final ordered = found.toList()..sort((a, b) => a.$1.compareTo(b.$1));
  var end = 0;
  return [
    for (final span in ordered)
      if (span.$1 >= end) (span.$1, end = span.$2),
  ];
}

String _formInSentence(CapturedWord word) {
  final translated = word.sentenceTranslation ?? '';
  final marks = _marked.allMatches(translated).toList();
  if (marks.length != 1) return word.translation!.trim();
  final form = marks.single.group(1)!.trim();
  final startsSentence = !_part.hasMatch(
    translated.substring(0, marks.single.start),
  );
  return startsSentence && word.targetLanguage != 'de'
      ? form[0].toLowerCase() + form.substring(1)
      : form;
}
