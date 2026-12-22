import '../utils/day.dart';
import 'captured_word.dart';
import 'sm2_card.dart';

const maxSentenceLength = 4000;
const maxTranslationLength = 2000;

String _clip(String text, int length) =>
    text.length <= length ? text : text.substring(0, length);

extension StudyWordRow on CapturedWord {
  Map<String, dynamic> toRow() => {
    'word': word,
    'translation': switch (translation) {
      final String text => _clip(text, maxTranslationLength),
      null => null,
    },
    'translation_source': translationSource?.name,
    'lemma': lemma,
    'sentence': _clip(sentence, maxSentenceLength),
    'study_sentence': studySentence,
    'sentence_translation': sentenceTranslation,
    'part_of_speech': partOfSpeech,
    'book_id': bookId,
    'book_title': bookTitle,
    'reader_occurrence': readerOccurrence,
    'auto_batch': autoBatch,
    'source_language': sourceLanguage,
    'target_language': targetLanguage,
    'added_at': addedAt.toUtc().toIso8601String(),
    'due': fsrsDue.toUtc().toIso8601String(),
    'fsrs_state': fsrsState,
    'step': step,
    'stability': stability,
    'difficulty': difficulty,
    'last_review': lastReview?.toUtc().toIso8601String(),
    'reps': reps,
    'lapses': lapses,
    'sm2_ease': sm2Card.ease,
    'sm2_interval': sm2Card.interval,
    'sm2_repetitions': sm2Card.repetitions,
    'sm2_due': sm2?.due.toUtc().toIso8601String(),
    'removed_at': removedAt?.toUtc().toIso8601String(),
  };
}

CapturedWord studyWordFromRow(Map<String, dynamic> row) => CapturedWord(
  word: row['word'] as String,
  translation: row['translation'] as String?,
  translationSource: translationSourceNamed(row['translation_source']),
  lemma: row['lemma'] as String?,
  sentence: row['sentence'] as String? ?? '',
  studySentence: row['study_sentence'] as String?,
  sentenceTranslation: row['sentence_translation'] as String?,
  partOfSpeech: row['part_of_speech'] as String?,
  bookId: row['book_id'] as String?,
  bookTitle: row['book_title'] as String?,
  readerOccurrence: row['reader_occurrence'] as String?,
  autoBatch: row['auto_batch'] as bool? ?? true,
  sourceLanguage: row['source_language'] as String,
  targetLanguage: row['target_language'] as String,
  addedAt: DateTime.parse(row['added_at'] as String).toLocal(),
  due: DateTime.parse(row['due'] as String).toLocal(),
  fsrsState: row['fsrs_state'] as int? ?? 1,
  step: row['step'] as int? ?? 0,
  stability: (row['stability'] as num?)?.toDouble(),
  difficulty: (row['difficulty'] as num?)?.toDouble(),
  lastReview: switch (row['last_review']) {
    final String value => DateTime.parse(value).toLocal(),
    _ => null,
  },
  removedAt: switch (row['removed_at']) {
    final String value => DateTime.parse(value).toLocal(),
    _ => null,
  },
  reps: row['reps'] as int? ?? 0,
  lapses: row['lapses'] as int? ?? 0,
  recallDays: {
    for (final at in row['recalled_at'] as List? ?? const [])
      dayNumber(DateTime.parse(at as String)),
  },
  sm2: switch (row['sm2_due']) {
    final String due => Sm2Card(
      due: DateTime.parse(due).toLocal(),
      ease: (row['sm2_ease'] as num?)?.toDouble() ?? sm2StartingEase,
      interval: row['sm2_interval'] as int? ?? 0,
      repetitions: row['sm2_repetitions'] as int? ?? 0,
    ),
    _ => null,
  },
);
