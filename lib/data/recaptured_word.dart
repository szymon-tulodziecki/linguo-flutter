import 'captured_word.dart';

extension RecapturedWord on CapturedWord {
  CapturedWord recapturedAs(CapturedWord captured) {
    final restored = copyWith(removedAt: () => null);
    if (captured.readerOccurrence == null || captured.sentence == sentence) {
      return restored;
    }
    return restored.copyWith(
      sentence: captured.sentence,
      readerOccurrence: captured.readerOccurrence,
      translationSource: translationSource == TranslationSource.context
          ? TranslationSource.word
          : translationSource,
      studySentence: () => null,
      sentenceTranslation: () => null,
    );
  }
}
