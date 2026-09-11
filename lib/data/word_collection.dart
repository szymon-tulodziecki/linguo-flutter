import 'captured_word.dart';

enum SetSort { recent, title, due }

class WordCollection {
  const WordCollection({
    required this.id,
    required this.title,
    required this.words,
  });
  final String id;
  final String title;
  final List<CapturedWord> words;
  int get due => words.where((w) => w.isDue && w.hasTranslation).length;
  int get known => words.where((w) => w.state == WordState.known).length;
  List<List<CapturedWord>> get batches => [
    for (var start = 0; start < words.length; start += 20)
      words.sublist(start, (start + 20).clamp(0, words.length)),
  ];

  static List<WordCollection> group(
    List<CapturedWord> words, {
    SetSort sort = SetSort.recent,
  }) {
    final groups = <String, Map<String, CapturedWord>>{};
    for (final word in words) {
      groups
          .putIfAbsent(word.collectionKey, () => {})
          .putIfAbsent(word.identity, () => word);
    }
    final result = groups.entries.map((entry) {
      final ordered = entry.value.values.toList()
        ..sort((a, b) {
          final date = a.addedAt.compareTo(b.addedAt);
          return date != 0 ? date : a.identity.compareTo(b.identity);
        });
      return WordCollection(
        id: entry.key,
        title: ordered.first.bookTitle ?? 'Collected words',
        words: ordered,
      );
    }).toList();
    result.sort(
      (a, b) => switch (sort) {
        SetSort.recent => b.words.last.addedAt.compareTo(a.words.last.addedAt),
        SetSort.title => a.title.toLowerCase().compareTo(b.title.toLowerCase()),
        SetSort.due => b.due.compareTo(a.due),
      },
    );
    return result;
  }
}
