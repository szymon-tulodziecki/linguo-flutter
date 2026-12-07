import 'package:epubx/epubx.dart';
import 'package:epubx/src/schema/opf/epub_metadata_identifier.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:linguo/data/captured_word.dart';
import 'package:linguo/data/word_collection.dart';
import 'package:linguo/services/library_service.dart';
import 'package:linguo/services/study_account.dart';
import 'package:linguo/services/study_preferences.dart';

EpubBook epubWithIdentifier(String? identifier) => EpubBook()
  ..Schema = (EpubSchema()
    ..Package = (EpubPackage()
      ..Metadata = (EpubMetadata()
        ..Identifiers = [
          if (identifier != null)
            EpubMetadataIdentifier()..Identifier = identifier,
        ])));

void main() {
  test('a book key comes from the EPUB identifier', () {
    expect(
      LibraryService.stableKey(
        epubWithIdentifier('urn:isbn:978|1'),
        'Title',
        'Author',
      ),
      'epub:urn:isbn:978/1',
    );
  });

  test('a book without an identifier is keyed by title and author', () {
    expect(
      LibraryService.stableKey(epubWithIdentifier(null), 'Title', 'Author'),
      'title:title/author',
    );
  });

  test(
    'renaming a book refiles its words and sets under the new key',
    () async {
      final account = StudyAccount.inMemory();
      final word = CapturedWord(
        word: 'skiff',
        sentence: '',
        bookId: '1700000000',
        addedAt: DateTime(2026),
        due: DateTime(2026),
      );
      await account.edit((store, _) => store.add(word));
      final before = WordCollection.group(account.words).single;
      await account.preferences.renameSet(before, 'batch-1', 'Boats');

      await account.renameBook('1700000000', 'epub:boats');

      final after = WordCollection.group(account.words).single;
      expect(after.words.single.bookId, 'epub:boats');
      final sets = account.preferences.collection(after.id).setsFor(after);
      expect(sets.single.title, 'Boats');
      expect(sets.single.words, [after.words.single.identity]);
    },
  );
}
