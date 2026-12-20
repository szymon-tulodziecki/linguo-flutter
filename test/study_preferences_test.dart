import 'package:flutter_test/flutter_test.dart';
import 'package:linguo/data/captured_word.dart';
import 'package:linguo/data/collection_options.dart';
import 'package:linguo/data/library_book.dart';
import 'package:linguo/data/reading_progress.dart';
import 'package:linguo/data/word_collection.dart';
import 'package:linguo/services/study_account.dart';
import 'package:linguo/services/study_preferences.dart';

WordCollection collectionOf(String bookId, int count) => WordCollection.group([
  for (var index = 0; index < count; index++)
    CapturedWord(
      word: 'word$index',
      sentence: '',
      bookId: bookId,
      addedAt: DateTime(2026).add(Duration(seconds: index)),
      due: DateTime(2026),
    ),
]).single;

void main() {
  test('existing preferences without e-ink stay in colour mode', () {
    final preferences = StudyPreferences()
      ..restore({'cardDesign': 'celestial', 'retypeMistakes': false});
    addTearDown(preferences.dispose);
    expect(preferences.einkMode, isFalse);
    expect(preferences.cardDesign, 'celestial');
    expect(preferences.retypeMistakes, isFalse);
  });

  test('card style, words per set and set copies survive reload', () async {
    final preferences = StudyAccount.inMemory().preferences;
    final book = collectionOf('a', 2);
    final copied = SetCopy(
      id: 'batch-1',
      title: 'Set 1',
      words: [book.words.first.identity],
    );
    await Future.wait([
      preferences.setWordsPerSet(5, book.words),
      preferences.setDesign('celestial'),
      preferences.setEinkMode(true),
      preferences.setCompactInterface(true),
      preferences.duplicateSet(book, copied),
    ]);
    await preferences.setWordsPerSet(30, book.words);
    await preferences.setRetypeMistakes(false);
    final loaded = StudyPreferences()..restore(preferences.toJson());
    addTearDown(loaded.dispose);
    expect(loaded.cardDesign, 'celestial');
    expect(loaded.retypeMistakes, isFalse);
    expect(loaded.einkMode, isTrue);
    expect(loaded.compactInterface, isTrue);
    expect(loaded.collection(book.id).size, 30);
    expect(loaded.collection('another book').size, 30);
    expect(loaded.collection(book.id).setsFor(book).last.words, [
      book.words.first.identity,
    ]);
  });

  test('invalid set sizes are rejected', () {
    final preferences = StudyPreferences();
    addTearDown(preferences.dispose);
    expect(() => preferences.setWordsPerSet(0, const []), throwsArgumentError);
  });

  test('only a book chooses the language it is read in', () async {
    final preferences = StudyAccount.inMemory().preferences;
    await preferences.setNativeLanguage('de');
    await preferences.setLanguages(from: 'fr', to: 'de', bookId: 'book');
    final loaded = StudyPreferences()..restore(preferences.toJson());
    addTearDown(loaded.dispose);
    expect(loaded.targetLanguage, 'de');
    expect(loaded.sourceFor('book', 'eng'), 'fr');
    expect(loaded.sourceFor('other', 'eng'), 'en');
    expect(loaded.sourceFor('other', null), 'en');

    await preferences.setLanguages(from: 'auto', to: 'de', bookId: 'book');
    expect(preferences.sourceFor('book', 'eng'), 'en');
    expect(preferences.toJson()['languages'], {
      'target': 'de',
      'books': <String, String>{},
    });
  });

  test('an account-wide reading language of an older client is ignored', () {
    final preferences = StudyPreferences()
      ..restore({
        'languages': {
          'source': 'fr',
          'target': 'de',
          'books': {'book': 'it', 'other': 'auto'},
        },
      });
    addTearDown(preferences.dispose);
    expect(preferences.sourceFor('new', 'eng'), 'en');
    expect(preferences.sourceFor('book', 'eng'), 'it');
    expect(preferences.selectionFor('other'), 'auto');
    expect(preferences.toJson()['languages'], {
      'target': 'de',
      'books': {'book': 'it'},
    });
  });

  test('a language pair that resolves to one language is refused', () {
    final preferences = StudyPreferences();
    addTearDown(preferences.dispose);
    expect(
      () => preferences.setLanguages(
        from: 'auto',
        to: 'en',
        bookId: 'book',
        bookLanguage: 'eng',
      ),
      throwsFormatException,
    );
  });

  test('fresh books start at zero, including single-chapter books', () {
    const book = LibraryBook(
      id: 'book',
      title: 'Book',
      author: 'A',
      fileName: 'b.epub',
      directory: '/tmp',
      chapterCount: 1,
    );
    expect(book.percentRead, 0);
    expect(book.copyWith(lastOpenedAt: DateTime.now()).percentRead, 0);
    expect(book.copyWith(readProgress: .42).percentRead, 42);
    expect(
      book
          .withProgress(
            ReadingProgress.fromRow(
              book.copyWith(readProgress: .42).progress.toRow(),
            ),
          )
          .percentRead,
      42,
    );
    expect(book.copyWith(chapterCount: 10, lastChapter: 3).percentRead, 30);
  });
}
