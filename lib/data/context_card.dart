import '../utils/sentence_text.dart';
import 'captured_word.dart';

const contextBatchSize = 10;
const maxContextLength = 600;

class ContextCard {
  const ContextCard({
    required this.translation,
    required this.lemma,
    required this.partOfSpeech,
    required this.useSentence,
    this.example,
    this.sentenceTranslation,
  });

  factory ContextCard.fromJson(Map<String, dynamic> json) => ContextCard(
    translation: json['translation'] as String,
    lemma: json['lemma'] as String,
    partOfSpeech: json['partOfSpeech'] as String,
    useSentence: json['useSentence'] as bool,
    example: json['example'] as String?,
    sentenceTranslation: json['sentenceTranslation'] as String?,
  );

  final String translation;
  final String lemma;
  final String partOfSpeech;
  final bool useSentence;
  final String? example;
  final String? sentenceTranslation;

  ContextCard withTranslation(String text) => ContextCard(
    translation: text,
    lemma: lemma,
    partOfSpeech: partOfSpeech,
    useSentence: useSentence,
    example: example,
    sentenceTranslation: sentenceTranslation,
  );

  CapturedWord applyTo(CapturedWord word) => word.copyWith(
    translation: translation,
    translationSource: TranslationSource.context,
    lemma: lemma,
    partOfSpeech: partOfSpeech,
    studySentence: () => useSentence ? word.sentence : example,
    sentenceTranslation: () => sentenceTranslation,
  );
}

extension ContextRequest on CapturedWord {
  Map<String, dynamic> toContextRequest() => {
    'word': word,
    'sentence': clipAround(sentence, word, maxContextLength),
    'rewrite':
        !isCompleteSentence(sentence, sourceLanguage) ||
        occurrencesOf(word, sentence).isEmpty,
  };
}

List<CapturedWord> nextContextBatch(
  List<CapturedWord> words, {
  Set<String> skip = const {},
}) {
  final open = words.where(
    (word) => word.awaitsContext && !skip.contains(word.captureKey),
  );
  final waiting = [
    ...open.where((word) => !word.hasTranslation),
    ...open.where((word) => word.hasTranslation),
  ];
  final first = waiting.firstOrNull;
  if (first == null) return [];
  return waiting
      .where(
        (word) =>
            word.sourceLanguage == first.sourceLanguage &&
            word.targetLanguage == first.targetLanguage,
      )
      .take(contextBatchSize)
      .toList();
}
