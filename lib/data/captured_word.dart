import '../utils/word_text.dart';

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
    required this.due,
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
  }) : _spelling = word,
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
  final DateTime due;
  final int fsrsState;
  final int step;
  final double? stability;
  final double? difficulty;
  final DateTime? lastReview;
  final int reps;
  final int lapses;

  String get key => word;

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
    final s = stability;
    if (s == null || reps == 0) return WordState.fresh;
    return s >= knownAfterDays ? WordState.known : WordState.learning;
  }

  int get daysUntilDue {
    final hours = due.difference(DateTime.now()).inHours;
    return hours <= 0 ? 0 : (hours / 24).ceil();
  }

  /// The same reading in another target language: a new card with its own
  /// review history and no translation yet.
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
    due: reviewed.due,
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
    DateTime? due,
    int? fsrsState,
    int? step,
    double? stability,
    double? difficulty,
    DateTime? lastReview,
    int? reps,
    int? lapses,
    String? bookId,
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
    due: due ?? this.due,
    fsrsState: fsrsState ?? this.fsrsState,
    step: step ?? this.step,
    stability: stability ?? this.stability,
    difficulty: difficulty ?? this.difficulty,
    lastReview: lastReview ?? this.lastReview,
    reps: reps ?? this.reps,
    lapses: lapses ?? this.lapses,
  );

  Map<String, dynamic> toJson() => {
    'word': word,
    'sentence': sentence,
    'translation': translation,
    'translationSource': translationSource?.name,
    'lemma': lemma,
    'studySentence': studySentence,
    'sentenceTranslation': sentenceTranslation,
    'partOfSpeech': partOfSpeech,
    'bookId': bookId,
    'bookTitle': bookTitle,
    'readerOccurrence': readerOccurrence,
    if (!autoBatch) 'autoBatch': false,
    'sourceLanguage': sourceLanguage,
    'targetLanguage': targetLanguage,
    'addedAt': addedAt.toIso8601String(),
    'due': due.toIso8601String(),
    'fsrsState': fsrsState,
    'step': step,
    'stability': stability,
    'difficulty': difficulty,
    'lastReview': lastReview?.toIso8601String(),
    'reps': reps,
    'lapses': lapses,
  };

  factory CapturedWord.fromJson(Map<String, dynamic> json) => CapturedWord(
    word: json['word'] as String,
    sentence: json['sentence'] as String? ?? '',
    translation: json['translation'] as String?,
    translationSource: translationSourceNamed(json['translationSource']),
    lemma: json['lemma'] as String?,
    studySentence: json['studySentence'] as String?,
    sentenceTranslation: json['sentenceTranslation'] as String?,
    partOfSpeech: json['partOfSpeech'] as String?,
    bookId: json['bookId'] as String?,
    bookTitle: json['bookTitle'] as String?,
    readerOccurrence: json['readerOccurrence'] as String?,
    autoBatch: json['autoBatch'] as bool? ?? true,
    sourceLanguage: json['sourceLanguage'] as String? ?? 'en',
    targetLanguage: json['targetLanguage'] as String? ?? 'pl',
    addedAt:
        DateTime.tryParse(json['addedAt'] as String? ?? '') ?? DateTime.now(),
    due: DateTime.tryParse(json['due'] as String? ?? '') ?? DateTime.now(),
    fsrsState: json['fsrsState'] as int? ?? 1,
    step: json['step'] as int? ?? 0,
    stability: (json['stability'] as num?)?.toDouble(),
    difficulty: (json['difficulty'] as num?)?.toDouble(),
    lastReview: DateTime.tryParse(json['lastReview'] as String? ?? ''),
    reps: json['reps'] as int? ?? 0,
    lapses: json['lapses'] as int? ?? 0,
  );
}
