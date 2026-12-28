import '../utils/word_text.dart';
import 'captured_word.dart';
import 'typing_hint.dart';

String? readerTranslation(CapturedWord word, String original) {
  final translation = word.translation;
  if (translation == null || !word.hasTranslation) return null;
  final form = word.studySentence == word.sentence
      ? formInSentence(word)
      : translation;
  return _keepsCapital(word, original) || _isGermanNoun(word)
      ? form[0].toUpperCase() + form.substring(1)
      : form;
}

bool _keepsCapital(CapturedWord word, String original) {
  if (original[0] == original[0].toLowerCase()) return false;
  return word.sourceLanguage != 'de' || _startsSentence(word);
}

bool _startsSentence(CapturedWord word) {
  final first = WordText.tokens.firstMatch(word.sentence)?.group(0);
  return first != null && WordText.normalize(first) == word.word;
}

bool _isGermanNoun(CapturedWord word) =>
    word.targetLanguage == 'de' && word.partOfSpeech == 'noun';
