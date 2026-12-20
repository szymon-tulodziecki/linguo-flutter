import 'package:epubx/epubx.dart';
import 'package:epubx/src/schema/opf/epub_metadata_identifier.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:linguo/data/captured_word.dart';
import 'package:linguo/data/word_collection.dart';
import 'package:linguo/services/library_service.dart';
import 'package:linguo/services/study_account.dart';
import 'package:linguo/services/study_preferences.dart';
import 'package:linguo/services/review_scheduler.dart';

import 'support/fake_study_server.dart';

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

  test('a renamed book keeps its words, sets and answers', () async {
    final fake = FakeStudyServer();
    final client = await fake.start();
    addTearDown(() => fake.server.close(force: true));
    addTearDown(client.dispose);
    final account = StudyAccount(client, 'account');
    await account.load();
    await account.edit(
      (store, _) => store.add(
        CapturedWord(
          word: 'skiff',
          translation: 'łódka',
          sentence: '',
          bookId: '1700000000',
          addedAt: DateTime(2026),
          due: DateTime(2026),
        ),
      ),
    );
    final before = WordCollection.group(account.words).single;
    await account.edit(
      (_, settings) => settings.renameSet(before, 'batch-1', 'Boats'),
    );
    for (final day in [1, 2, 3]) {
      await account.edit(
        (store, _) => store.saveReview(
          ReviewScheduler.grade(
            account.words.single,
            true,
            at: DateTime(2026, 12, day, 20),
          ),
        ),
      );
    }

    await account.renameBook('1700000000', 'epub:boats');

    final after = WordCollection.group(account.words).single;
    expect(after.words.single.bookId, 'epub:boats');
    expect(after.words.single.recallDays, hasLength(3));
    final learning = account.preferences.path(account.words).current!;
    expect(learning.set.title, 'Boats');
    expect(learning.set.words, [after.words.single.identity]);
    expect(learning.canBeMarkedLearned, isTrue);

    await account.edit(
      (_, settings) => settings.markSetLearned(after, 'batch-1', account.words),
    );
    final again = StudyAccount(client, 'account');
    await again.load();
    expect(again.preferences.path(again.words).sets.single.set.learned, isTrue);
  });
}
