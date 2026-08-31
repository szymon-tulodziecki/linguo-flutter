class LibraryBook {
  const LibraryBook({
    required this.id,
    required this.title,
    required this.author,
    required this.filePath,
    required this.chapterCount,
    this.coverPath,
    this.lastChapter = 0,
  });

  final String id;
  final String title;
  final String author;
  final String filePath;
  final String? coverPath;
  final int chapterCount;
  final int lastChapter;

  int get percentRead =>
      chapterCount <= 1 ? 0 : ((lastChapter / (chapterCount - 1)) * 100).round();

  LibraryBook copyWith({int? lastChapter}) => LibraryBook(
    id: id,
    title: title,
    author: author,
    filePath: filePath,
    coverPath: coverPath,
    chapterCount: chapterCount,
    lastChapter: lastChapter ?? this.lastChapter,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'author': author,
    'filePath': filePath,
    'coverPath': coverPath,
    'chapterCount': chapterCount,
    'lastChapter': lastChapter,
  };

  factory LibraryBook.fromJson(Map<String, dynamic> json) => LibraryBook(
    id: json['id'] as String,
    title: json['title'] as String,
    author: json['author'] as String,
    filePath: json['filePath'] as String,
    coverPath: json['coverPath'] as String?,
    chapterCount: json['chapterCount'] as int,
    lastChapter: json['lastChapter'] as int? ?? 0,
  );
}
