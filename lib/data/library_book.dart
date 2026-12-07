import 'reading_progress.dart';

class LibraryBook {
  const LibraryBook({
    required this.id,
    required this.title,
    required this.author,
    required this.fileName,
    required this.directory,
    required this.chapterCount,
    this.coverName,
    this.lastChapter = 0,
    this.lastOpenedAt,
    this.coverColor,
    this.language,
    this.lastOffset = 0,
    this.readProgress,
    this.legacyIds = const [],
  });

  final String id;
  final String title;
  final String author;
  final String fileName;
  final String? coverName;
  final String directory;
  final int chapterCount;
  final int lastChapter;
  final DateTime? lastOpenedAt;
  final int? coverColor;
  final String? language;
  final int lastOffset;
  final double? readProgress;

  /// Ids this book had before ids came from the EPUB itself; accounts may
  /// still file words under them.
  final List<String> legacyIds;

  String get filePath => '$directory/$fileName';

  String? get coverPath => coverName == null ? null : '$directory/$coverName';

  int get percentRead {
    if (readProgress != null) return (readProgress!.clamp(0, 1) * 100).round();
    if (chapterCount <= 0) return 0;
    return ((lastChapter / chapterCount) * 100).clamp(0, 100).round();
  }

  LibraryBook copyWith({
    int? lastChapter,
    int? chapterCount,
    DateTime? lastOpenedAt,
    int? lastOffset,
    double? readProgress,
  }) => LibraryBook(
    id: id,
    title: title,
    author: author,
    fileName: fileName,
    coverName: coverName,
    directory: directory,
    chapterCount: chapterCount ?? this.chapterCount,
    lastChapter: lastChapter ?? this.lastChapter,
    lastOpenedAt: lastOpenedAt ?? this.lastOpenedAt,
    coverColor: coverColor,
    language: language,
    lastOffset: lastOffset ?? this.lastOffset,
    readProgress: readProgress ?? this.readProgress,
    legacyIds: legacyIds,
  );

  LibraryBook withProgress(ReadingProgress? progress) => progress == null
      ? this
      : LibraryBook(
          id: id,
          title: title,
          author: author,
          fileName: fileName,
          coverName: coverName,
          directory: directory,
          chapterCount: progress.chapterCount ?? chapterCount,
          lastChapter: progress.chapter,
          lastOpenedAt: progress.openedAt,
          coverColor: coverColor,
          language: language,
          lastOffset: progress.chapterOffset,
          readProgress: progress.fraction,
          legacyIds: legacyIds,
        );

  ReadingProgress get progress => ReadingProgress(
    bookKey: id,
    chapter: lastChapter,
    chapterOffset: lastOffset,
    fraction: readProgress,
    chapterCount: chapterCount,
    openedAt: lastOpenedAt,
  );

  bool get hasProgress =>
      lastOpenedAt != null || lastChapter > 0 || lastOffset > 0;

  LibraryBook withId(String newId) => LibraryBook(
    id: newId,
    title: title,
    author: author,
    fileName: fileName,
    coverName: coverName,
    directory: directory,
    chapterCount: chapterCount,
    lastChapter: lastChapter,
    lastOpenedAt: lastOpenedAt,
    coverColor: coverColor,
    language: language,
    lastOffset: lastOffset,
    readProgress: readProgress,
    legacyIds: [...legacyIds, id],
  );

  LibraryBook withoutProgress() => LibraryBook(
    id: id,
    title: title,
    author: author,
    fileName: fileName,
    coverName: coverName,
    directory: directory,
    chapterCount: chapterCount,
    coverColor: coverColor,
    language: language,
    legacyIds: legacyIds,
  );

  LibraryBook withCoverColor(int colour) => LibraryBook(
    id: id,
    title: title,
    author: author,
    fileName: fileName,
    coverName: coverName,
    directory: directory,
    chapterCount: chapterCount,
    lastChapter: lastChapter,
    lastOpenedAt: lastOpenedAt,
    coverColor: colour,
    language: language,
    lastOffset: lastOffset,
    readProgress: readProgress,
    legacyIds: legacyIds,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'author': author,
    'fileName': fileName,
    'coverName': coverName,
    'chapterCount': chapterCount,
    'coverColor': coverColor,
    'language': language,
    if (legacyIds.isNotEmpty) 'legacyIds': legacyIds,
  };

  factory LibraryBook.fromJson(Map<String, dynamic> json, String directory) =>
      LibraryBook(
        id: json['id'] as String,
        title: json['title'] as String,
        author: json['author'] as String,
        fileName: json['fileName'] as String,
        coverName: json['coverName'] as String?,
        directory: directory,
        chapterCount: json['chapterCount'] as int,
        lastChapter: json['lastChapter'] as int? ?? 0,
        lastOpenedAt: DateTime.tryParse(json['lastOpenedAt'] as String? ?? ''),
        coverColor: json['coverColor'] as int?,
        language: json['language'] as String?,
        lastOffset: json['lastOffset'] as int? ?? 0,
        readProgress: (json['readProgress'] as num?)?.toDouble(),
        legacyIds: List<String>.from(json['legacyIds'] as List? ?? []),
      );
}
