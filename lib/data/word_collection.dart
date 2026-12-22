import '../utils/word_text.dart';
import 'captured_word.dart';
import 'vocabulary.dart';

enum SetSort { recent, title, due }

class WordCollection {
  WordCollection({required this.id, required this.title, required this.words});
  final String id;
  final String title;
  final List<CapturedWord> words;

  CapturedWord newWord(String spelling, String translation, DateTime at) {
    final source = words.first;
    return CapturedWord(
      word: spelling,
      translation: translation,
      translationSource: WordText.normalize(translation).isEmpty
          ? null
          : TranslationSource.manual,
      sentence: '',
      bookId: source.bookId,
      bookTitle: source.bookTitle,
      sourceLanguage: source.sourceLanguage,
      targetLanguage: source.targetLanguage,
      addedAt: at,
      due: at,
    );
  }

  WordCollection withWord(CapturedWord word) {
    final known = words.any((item) => item.identity == word.identity);
    return WordCollection(
      id: id,
      title: title,
      words: [
        for (final item in words) item.identity == word.identity ? word : item,
        if (!known) word,
      ],
    );
  }

  WordCollection withSetEntry(CapturedWord word) => WordCollection(
    id: id,
    title: title,
    words: Vocabulary(words).withSetEntry(word, mustBeNew: false).words,
  );

  WordCollection withTitle(String title) =>
      WordCollection(id: id, title: title, words: words);

  late final Map<String, CapturedWord> _byIdentity = {
    for (final word in words) word.identity: word,
  };

  bool contains(String identity) => _byIdentity.containsKey(identity);

  List<CapturedWord> select(Iterable<String> identities) => identities
      .map((identity) => _byIdentity[identity])
      .whereType<CapturedWord>()
      .toList();

  int get due => words.where((w) => w.isDue && w.hasTranslation).length;
  int get known => words.where((w) => w.state == WordState.known).length;
  List<List<CapturedWord>> get batches => batchesOf(20);
  List<List<CapturedWord>> batchesOf(int size) {
    if (size <= 0) throw ArgumentError.value(size);
    return [
      for (var start = 0; start < words.length; start += size)
        words.sublist(start, (start + size).clamp(0, words.length)),
    ];
  }

  static WordCollection? find(List<CapturedWord> words, String id) {
    for (final collection in group(words)) {
      if (collection.id == id) return collection;
    }
    return null;
  }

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
    return result..sort(
      (a, b) => switch (sort) {
        SetSort.recent => b.words.last.addedAt.compareTo(a.words.last.addedAt),
        SetSort.title => a.title.toLowerCase().compareTo(b.title.toLowerCase()),
        SetSort.due => b.due.compareTo(a.due),
      },
    );
  }
}
