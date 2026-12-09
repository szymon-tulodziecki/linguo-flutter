import 'captured_word.dart';
import 'collection_options.dart';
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

  int wordCount(SetCopy set) {
    final members = {for (final word in collection.words) word.identity};
    return set.words.where(members.contains).length;
  }
}

List<CatalogEntry> buildCatalog(
  List<CapturedWord> words, {
  required SetSort sort,
  required CollectionOptions Function(String collectionId) optionsFor,
  required String query,
}) => searchCatalog([
  for (final collection in WordCollection.group(words, sort: sort))
    (collection, optionsFor(collection.id).setsFor(collection)),
], query);

int matchingSetCount(List<CatalogEntry> entries) =>
    entries.fold(0, (count, entry) => count + entry.matches.length);

/// A book matching the query shows all its sets, even none; otherwise only
/// sets whose title matches, and the book is hidden when none do.
List<CatalogEntry> searchCatalog(
  Iterable<(WordCollection, List<SetCopy>)> collections,
  String query,
) {
  final needle = query.trim().toLowerCase();
  return [
    for (final (collection, sets) in collections)
      if (collection.title.toLowerCase().contains(needle))
        CatalogEntry(collection: collection, sets: sets, matches: sets)
      else if (sets.where((set) => set.title.toLowerCase().contains(needle))
          case final matches when matches.isNotEmpty)
        CatalogEntry(
          collection: collection,
          sets: sets,
          matches: matches.toList(),
        ),
  ];
}

/// While searching, books start expanded and a tap collapses them.
bool isCatalogEntryExpanded({required String query, required bool toggled}) =>
    query.trim().isEmpty ? toggled : !toggled;
