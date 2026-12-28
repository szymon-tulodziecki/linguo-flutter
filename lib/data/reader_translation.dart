import '../utils/word_text.dart';
import 'captured_word.dart';
import 'typing_hint.dart';

String? readerTranslation(CapturedWord word) {
  final translation = word.translation;
  if (translation == null || !word.hasTranslation) return null;
  final form = word.studySentence == word.sentence
      ? formInSentence(word)
      : translation;
  return _startsSentence(word)
      ? form[0].toUpperCase() + form.substring(1)
      : form;
}

bool _startsSentence(CapturedWord word) {
  final first = WordText.tokens.firstMatch(word.sentence)?.group(0);
  return first != null &&
      WordText.normalize(first) == word.word &&
      first[0] != first[0].toLowerCase();
}
