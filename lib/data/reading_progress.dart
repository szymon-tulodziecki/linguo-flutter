import '../utils/day.dart';

class ReadingProgress {
  const ReadingProgress({
    required this.bookKey,
    this.chapter = 0,
    this.chapterOffset = 0,
    this.fraction,
    this.chapterCount,
    this.openedAt,
    this.earlierDays = const {},
  });

  final String bookKey;
  final int chapter;
  final int chapterOffset;
  final double? fraction;
  final int? chapterCount;
  final DateTime? openedAt;
  final Set<String> earlierDays;

  Set<String> get readDays => {
    ...earlierDays,
    if (openedAt case final opened?) dayName(dayOf(opened)),
  };

  ReadingProgress alsoReadOn(Set<String> days) => ReadingProgress(
    bookKey: bookKey,
    chapter: chapter,
    chapterOffset: chapterOffset,
    fraction: fraction,
    chapterCount: chapterCount,
    openedAt: openedAt,
    earlierDays: {...earlierDays, ...days},
  );

  Map<String, dynamic> toRow() => {
    'book_key': bookKey,
    'chapter': chapter,
    'chapter_offset': chapterOffset,
    'progress': fraction,
    'chapter_count': chapterCount,
    'opened_at': openedAt?.toUtc().toIso8601String(),
  };

  Map<String, dynamic> toBookmark() => {
    ...toRow(),
    'read_on': [...readDays],
  };

  factory ReadingProgress.fromRow(Map<String, dynamic> row) => ReadingProgress(
    bookKey: row['book_key'] as String,
    chapter: row['chapter'] as int? ?? 0,
    chapterOffset: row['chapter_offset'] as int? ?? 0,
    fraction: (row['progress'] as num?)?.toDouble(),
    chapterCount: row['chapter_count'] as int?,
    openedAt: DateTime.tryParse(row['opened_at'] as String? ?? '')?.toLocal(),
    earlierDays: {...(row['read_on'] as List? ?? []).cast<String>()},
  );
}
