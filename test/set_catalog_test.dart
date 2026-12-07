import 'package:flutter_test/flutter_test.dart';
import 'package:linguo/data/captured_word.dart';
import 'package:linguo/data/collection_options.dart';
import 'package:linguo/data/set_catalog.dart';
import 'package:linguo/data/word_collection.dart';

WordCollection book(String title) => WordCollection.group([
  CapturedWord(
    word: 'word',
    sentence: '',
    bookId: title,
    bookTitle: title,
    addedAt: DateTime(2026),
    due: DateTime(2026),
  ),
]).single;

SetCopy set(String title) => SetCopy(id: title, title: title, words: []);

void main() {
  test('a book matching the search lists all its sets', () {
    final entries = searchCatalog([
      (book('Moby Dick'), [set('Verbs'), set('Boats')]),
    ], 'moby');
    expect(entries.single.matches.map((entry) => entry.title), [
      'Verbs',
      'Boats',
    ]);
  });

  test('a book whose title does not match lists only matching sets', () {
    final entries = searchCatalog([
      (book('Moby Dick'), [set('Verbs'), set('Boats')]),
    ], 'boat');
    expect(entries.single.matches.map((entry) => entry.title), ['Boats']);
  });

  test('a book with no match in its title or sets is hidden', () {
    expect(
      searchCatalog([
        (book('Moby Dick'), [set('Verbs')]),
      ], 'kraken'),
      isEmpty,
    );
  });

  test('a book without sets stays listed', () {
    expect(searchCatalog([(book('Moby Dick'), <SetCopy>[])], ''), hasLength(1));
  });

  test('books start expanded while searching and a tap collapses them', () {
    expect(isCatalogEntryExpanded(query: 'moby', toggled: false), isTrue);
    expect(isCatalogEntryExpanded(query: 'moby', toggled: true), isFalse);
    expect(isCatalogEntryExpanded(query: '', toggled: false), isFalse);
  });

  test('deleting a set keeps its words out of automatic sets', () {
    final collection = book('Moby Dick');
    final options = const CollectionOptions().withoutSet(collection, 'batch-1');
    expect(options.setsFor(collection), isEmpty);
    expect(options.detached, [collection.words.single.identity]);
  });
}
