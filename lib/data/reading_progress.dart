class ReadingProgress {
  const ReadingProgress({
    required this.bookKey,
    this.chapter = 0,
    this.chapterOffset = 0,
    this.fraction,
    this.chapterCount,
    this.openedAt,
  });

  final String bookKey;
  final int chapter;
  final int chapterOffset;
  final double? fraction;
  final int? chapterCount;
  final DateTime? openedAt;

  Map<String, dynamic> toRow() => {
    'book_key': bookKey,
    'chapter': chapter,
    'chapter_offset': chapterOffset,
    'progress': fraction,
    'chapter_count': chapterCount,
    'opened_at': openedAt?.toUtc().toIso8601String(),
  };

  factory ReadingProgress.fromRow(Map<String, dynamic> row) => ReadingProgress(
    bookKey: row['book_key'] as String,
    chapter: row['chapter'] as int? ?? 0,
    chapterOffset: row['chapter_offset'] as int? ?? 0,
    fraction: (row['progress'] as num?)?.toDouble(),
    chapterCount: row['chapter_count'] as int?,
    openedAt: DateTime.tryParse(row['opened_at'] as String? ?? '')?.toLocal(),
  );
}
