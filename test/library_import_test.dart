import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:linguo/services/epub_file.dart';
import 'package:linguo/services/library_service.dart';
import 'package:linguo/services/study.dart';
import 'package:linguo/services/study_account.dart';
import 'package:linguo/services/study_outbox.dart';

import 'support/fake_study_server.dart';
import 'support/sample_epub.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory root;
  Directory library() => Directory('${root.path}/library');
  File index() => File('${library().path}/index.json');

  setUpAll(() {
    HttpOverrides.global = null;
    root = Directory.systemTemp.createTempSync('library');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('plugins.flutter.io/path_provider'),
          (_) async => root.path,
        );
  });
  setUp(() {
    if (library().existsSync()) library().deleteSync(recursive: true);
    library().createSync();
  });
  tearDownAll(() => root.deleteSync(recursive: true));

  Future<ImportResult> import(List<int> bytes) {
    final file = File('${root.path}/picked.epub')..writeAsBytesSync(bytes);
    return LibraryService.importFile(file.path);
  }

  void store(List<Map<String, Object?>> books, {List<int>? bytes}) {
    for (final book in books) {
      File('${library().path}/${book['fileName']}')
          .writeAsBytesSync(bytes ?? epub());
    }
    index().writeAsStringSync(jsonEncode(books));
  }

  Map<String, Object?> stored(String id, {int? lastChapter}) => {
    'id': id,
    'title': 'Lantern',
    'author': 'Author',
    'fileName': '$id.epub',
    'chapterCount': 1,
    'lastChapter': ?lastChapter,
  };

  test('a book is added to the library', () async {
    expect((await import(epub())).book!.title, 'Lantern');
    expect(await LibraryService.load(StudyAccount.inMemory()), hasLength(1));
  });

  test('refused files explain why without raw exceptions', () async {
    final large = epub(
      extra: {'font.ttf': Uint8List(smallestArchiveBudget + 1)},
    );
    expect((await import(large)).error, 'This book is too large to open.');
    expect(
      (await import([1, 2, 3])).error,
      'Could not open the file. It is damaged or not an EPUB.',
    );
    expect(await LibraryService.load(StudyAccount.inMemory()), isEmpty);
  });

  test('a deeply nested table of contents does not break the import', () async {
    var points = '';
    for (var number = 5000; number > 0; number--) {
      points = tocPoint(number, points);
    }
    final result = await import(epub(points: points));
    expect(result.book != null || result.error != null, isTrue);
  });

  test('an old book that cannot be read keeps its id', () async {
    store([stored('123')], bytes: [1, 2, 3]);
    final books = await LibraryService.load(StudyAccount.inMemory());
    expect(books.single.id, '123');
  });

  test('two old books with one key do not rewrite the index forever', () async {
    store([stored('123'), stored('456')]);
    await LibraryService.load(StudyAccount.inMemory());
    final revision = LibraryService.revision.value;
    final books = await LibraryService.load(StudyAccount.inMemory());
    expect(books.map((book) => book.id), ['title:lantern/author', '456']);
    expect(LibraryService.revision.value, revision);
  });

  test('a refused position from an old library is reported', () async {
    final fake = FakeStudyServer()..refuse.add('bad');
    final client = await fake.start();
    addTearDown(() async {
      await client.dispose();
      await fake.server.close(force: true);
    });
    store([stored('bad', lastChapter: 3), stored('good', lastChapter: 4)]);
    final outbox = await StudyOutbox.open('user', directory: () async => root);
    final study = Study(StudyAccount(client, 'user', outbox: outbox));
    await study.account.load();
    await LibraryService.adoptDeviceLibrary(study.account);
    await study.syncThenTranslate();
    expect(fake.progress.single['book_key'], 'good');
    expect(study.syncProblem.value, contains('1 reading position'));
    expect(outbox.isEmpty, isTrue);
  });
}
