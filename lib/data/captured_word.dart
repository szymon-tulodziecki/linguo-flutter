import '../utils/word_text.dart';
import 'review_algorithm.dart';
import 'sm2_card.dart';

part 'captured_word_json.dart';

enum WordState { fresh, learning, known }

enum TranslationSource { context, word, manual }

const knownAfterDays = 21.0;

TranslationSource? translationSourceNamed(Object? name) =>
    TranslationSource.values.where((source) => source.name == name).firstOrNull;

class CapturedWord {
  const CapturedWord({
    required String word,
    required this.sentence,
    required this.addedAt,
    required DateTime due,
    String? translation,
    this.translationSource,
    this.lemma,
    this.studySentence,
    this.sentenceTranslation,
    this.partOfSpeech,
    this.bookId,
    this.bookTitle,
    this.readerOccurrence,
    this.autoBatch = true,
    this.sourceLanguage = 'en',
    this.targetLanguage = 'pl',
    this.fsrsState = 1,
    this.step = 0,
    this.stability,
    this.difficulty,
    this.lastReview,
    this.reps = 0,
    this.lapses = 0,
    this.sm2,
    this.algorithm = ReviewAlgorithm.fsrs,
  }) : fsrsDue = due,
       _spelling = word,
       _translationText = translation;

  final String _spelling;
  final String? _translationText;
  String get word => WordText.normalize(_spelling);
  String? get translation {
    final text = _translationText;
    if (text == null) return null;
    final normalized = WordText.normalize(text);
    return normalized.isEmpty ? null : normalized;
  }

  final TranslationSource? translationSource;
  final String? lemma;
  final String sentence;
  final String? studySentence;
  final String? sentenceTranslation;
  final String? partOfSpeech;
  final String? bookId;
  final String? bookTitle;

  final String? readerOccurrence;
  final bool autoBatch;
  final String sourceLanguage;
  final String targetLanguage;
  final DateTime addedAt;
  final DateTime fsrsDue;
  final Sm2Card? sm2;
  final ReviewAlgorithm algorithm;
  final int fsrsState;
  final int step;
  final double? stability;
  final double? difficulty;
  final DateTime? lastReview;
  final int reps;
  final int lapses;

  String get key => word;

  Sm2Card get sm2Card =>
      sm2 ??
      Sm2Card.continuing(
        due: fsrsDue,
        since: lastReview ?? addedAt,
        reps: reps,
      );

  DateTime get due => algorithm == ReviewAlgorithm.sm2 ? sm2Card.due : fsrsDue;

  CapturedWord scheduledBy(ReviewAlgorithm algorithm) =>
      algorithm == this.algorithm ? this : copyWith(algorithm: algorithm);

  String get collectionKey =>
      '${bookId ?? bookTitle ?? 'unassigned'}|$sourceLanguage|$targetLanguage';
  String get identity => '$collectionKey|$key';
  bool get hasTranslation =>
      sourceLanguage != targetLanguage &&
      translation?.trim().isNotEmpty == true;

  String get captureKey => '$identity|${addedAt.microsecondsSinceEpoch}';
  bool get needsTranslation =>
      sourceLanguage != targetLanguage && translation == null;
  bool get awaitsContext =>
      needsTranslation ||
      (sourceLanguage != targetLanguage &&
          translationSource == TranslationSource.word);

  bool get isDue => !due.isAfter(DateTime.now());

  WordState get state {
    final s = algorithm == ReviewAlgorithm.sm2
        ? sm2Card.interval.toDouble()
        : stability;
    if (s == null || reps == 0) return WordState.fresh;
    return s >= knownAfterDays ? WordState.known : WordState.learning;
  }

  int get daysUntilDue {
    final hours = due.difference(DateTime.now()).inHours;
    return hours <= 0 ? 0 : (hours / 24).ceil();
  }

  CapturedWord inLanguage(String target, DateTime at) => CapturedWord(
    word: word,
    sentence: sentence,
    bookId: bookId,
    bookTitle: bookTitle,
    sourceLanguage: sourceLanguage,
    targetLanguage: target,
    due: at,
    addedAt: at,
    autoBatch: false,
  );

  CapturedWord withReviewFrom(CapturedWord reviewed) => copyWith(
    fsrsDue: reviewed.fsrsDue,
    sm2: reviewed.sm2,
    fsrsState: reviewed.fsrsState,
    step: reviewed.step,
    stability: reviewed.stability,
    difficulty: reviewed.difficulty,
    lastReview: reviewed.lastReview,
    reps: reviewed.reps,
    lapses: reviewed.lapses,
  );

  CapturedWord withManualTranslation(String text) {
    final edited = copyWith(
      translation: text.trim(),
      translationSource: TranslationSource.manual,
    );
    if (edited.translation == translation) return edited;
    return edited.copyWith(
      studySentence: () => studySentence == sentence ? sentence : null,
      sentenceTranslation: () => null,
    );
  }

  CapturedWord copyWith({
    String? translation,
    TranslationSource? translationSource,
    String? lemma,
    String? Function()? studySentence,
    String? Function()? sentenceTranslation,
    String? partOfSpeech,
    DateTime? fsrsDue,
    int? fsrsState,
    int? step,
    double? stability,
    double? difficulty,
    DateTime? lastReview,
    int? reps,
    int? lapses,
    String? bookId,
    Sm2Card? sm2,
    ReviewAlgorithm? algorithm,
  }) => CapturedWord(
    word: word,
    sentence: sentence,
    translation: translation ?? this.translation,
    translationSource: translationSource ?? this.translationSource,
    lemma: lemma ?? this.lemma,
    studySentence: studySentence == null ? this.studySentence : studySentence(),
    sentenceTranslation: sentenceTranslation == null
        ? this.sentenceTranslation
        : sentenceTranslation(),
    partOfSpeech: partOfSpeech ?? this.partOfSpeech,
    bookId: bookId ?? this.bookId,
    bookTitle: bookTitle,
    readerOccurrence: readerOccurrence,
    autoBatch: autoBatch,
    sourceLanguage: sourceLanguage,
    targetLanguage: targetLanguage,
    addedAt: addedAt,
    due: fsrsDue ?? this.fsrsDue,
    fsrsState: fsrsState ?? this.fsrsState,
    step: step ?? this.step,
    stability: stability ?? this.stability,
    difficulty: difficulty ?? this.difficulty,
    lastReview: lastReview ?? this.lastReview,
    reps: reps ?? this.reps,
    lapses: lapses ?? this.lapses,
    sm2: sm2 ?? this.sm2,
    algorithm: algorithm ?? this.algorithm,
  );

  Map<String, dynamic> toJson() => _wordToJson(this);

  factory CapturedWord.fromJson(Map<String, dynamic> json) =>
      _wordFromJson(json);
}
