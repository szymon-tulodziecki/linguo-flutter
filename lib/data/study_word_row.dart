import 'captured_word.dart';

extension StudyWordRow on CapturedWord {
  Map<String, dynamic> toRow() => {
    'word': word,
    'translation': translation,
    'sentence': sentence,
    'part_of_speech': partOfSpeech,
    'book_id': bookId,
    'book_title': bookTitle,
    'reader_occurrence': readerOccurrence,
    'auto_batch': autoBatch,
    'source_language': sourceLanguage,
    'target_language': targetLanguage,
    'added_at': addedAt.toUtc().toIso8601String(),
    'due': due.toUtc().toIso8601String(),
    'fsrs_state': fsrsState,
    'step': step,
    'stability': stability,
    'difficulty': difficulty,
    'last_review': lastReview?.toUtc().toIso8601String(),
    'reps': reps,
    'lapses': lapses,
  };
}

CapturedWord studyWordFromRow(Map<String, dynamic> row) => CapturedWord(
  word: row['word'] as String,
  translation: row['translation'] as String?,
  sentence: row['sentence'] as String? ?? '',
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
  reps: row['reps'] as int? ?? 0,
  lapses: row['lapses'] as int? ?? 0,
);

class VocabularyChanges {
  const VocabularyChanges({required this.upserts, required this.deletes});

  factory VocabularyChanges.between(
    List<CapturedWord> before,
    List<CapturedWord> after,
  ) {
    final previous = {
      for (final word in before) word.identity: word.toRow().toString(),
    };
    final remaining = {for (final word in after) word.identity};
    return VocabularyChanges(
      upserts: [
        for (final word in after)
          if (previous[word.identity] != word.toRow().toString()) word.toRow(),
      ],
      deletes: [
        for (final identity in previous.keys)
          if (!remaining.contains(identity)) identity,
      ],
    );
  }

  final List<Map<String, dynamic>> upserts;
  final List<String> deletes;

  bool get isEmpty => upserts.isEmpty && deletes.isEmpty;
}
