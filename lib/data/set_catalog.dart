import 'captured_word.dart';
import 'collection_options.dart';
import 'library_book.dart';
import 'word_collection.dart';

class CatalogEntry {
  const CatalogEntry({
    required this.collection,
    required this.sets,
    required this.matches,
  });

  final WordCollection collection;
  final List<SetCopy> sets;
  final List<SetCopy> matches;

  bool isExpanded(String query, Set<String> toggled) => isCatalogEntryExpanded(
    query: query,
    toggled: toggled.contains(collection.id),
  );

  List<CapturedWord> wordsIn(SetCopy set) => collection.select(set.words);

  int wordCount(SetCopy set) => wordsIn(set).length;
}

LibraryBook? sourceBook(CapturedWord word, List<LibraryBook> books) => books
    .where(
      (book) => word.bookId != null
          ? book.id == word.bookId
          : book.title == word.bookTitle,
    )
    .singleOrNull;

List<CatalogEntry> buildCatalog(
  List<CapturedWord> words, {
  required SetSort sort,
  required CollectionOptions Function(String collectionId) optionsFor,
  required String query,
  List<LibraryBook> books = const [],
  bool searchWords = false,
}) {
  final collections = [
    for (final collection in WordCollection.group(words, sort: sort))
      collection.withTitle(
        sourceBook(collection.words.first, books)?.title ?? collection.title,
      ),
  ];
  if (sort == SetSort.title) {
    collections.sort(
      (a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()),
    );
  }
  return searchCatalog(
    [
      for (final collection in collections)
        (collection, optionsFor(collection.id).setsFor(collection)),
    ],
    query,
    searchWords: searchWords,
  );
}

int matchingSetCount(List<CatalogEntry> entries) =>
    entries.fold(0, (count, entry) => count + entry.matches.length);

List<CatalogEntry> searchCatalog(
  Iterable<(WordCollection, List<SetCopy>)> collections,
  String query, {
  bool searchWords = false,
}) {
  final needle = query.trim().toLowerCase();
  bool matchesSet(WordCollection collection, SetCopy set) =>
      set.title.toLowerCase().contains(needle) ||
      searchWords &&
          collection.words.any(
            (word) =>
                (word.word.contains(needle) ||
                    (word.translation?.contains(needle) ?? false)) &&
                set.words.contains(word.identity),
          );
  return [
    for (final (collection, sets) in collections)
      if (collection.title.toLowerCase().contains(needle))
        CatalogEntry(collection: collection, sets: sets, matches: sets)
      else if (sets.where((set) => matchesSet(collection, set))
          case final matches when matches.isNotEmpty)
        CatalogEntry(
          collection: collection,
          sets: sets,
          matches: matches.toList(),
        ),
  ];
}

bool isCatalogEntryExpanded({required String query, required bool toggled}) =>
    query.trim().isEmpty ? toggled : !toggled;
