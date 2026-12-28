import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:linguo/data/context_card.dart';
import 'package:linguo/data/library_book.dart';
import 'package:linguo/data/reading_progress.dart';
import 'package:linguo/services/study_account.dart';
import 'package:linguo/services/study_outbox.dart';
import 'package:linguo/services/translation_queue.dart';
import 'package:linguo/services/word_capture.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'support/fake_study_server.dart';

import 'package:linguo/services/study.dart';

const book = LibraryBook(
  id: 'offline',
  title: 'Book',
  author: '',
  fileName: '',
  directory: '/tmp',
  chapterCount: 1,
);

void main() {
  late Directory folder;
  late FakeStudyServer fake;
  late SupabaseClient client;
  final messages = <String>[];

  Future<StudyOutbox> restart() =>
      StudyOutbox.open('user', directory: () async => folder);

  late Study study;

  Future<WordCapture> reader() async {
    final capture = WordCapture(
      study: study,
      book: book,
      onMessage: messages.add,
    );
    await capture.load(chapters: ['An apple and a pear.']);
    return capture;
  }

  setUp(() async {
    folder = await Directory.systemTemp.createTemp('outbox');
    fake = FakeStudyServer();
    client = await fake.start();
    messages.clear();
  });

  tearDown(() async {
    await client.dispose();
    await fake.server.close(force: true);
    await folder.delete(recursive: true);
  });

  test(
    'words captured offline reach the account once after a restart',
    () async {
      fake.offline = true;
      final offline = StudyAccount(client, 'user', outbox: await restart());
      await expectLater(offline.load(), throwsA(anything));
      study = Study(offline);
      final capture = await reader();
      await capture.capture('Apple', '0:3', 'An apple and a pear.');
      await capture.capture('pear', '0:15', 'An apple and a pear.');
      await capture.capture('apple', '0:30', 'Another apple.');
      expect(messages, isEmpty);
      expect(capture.marked, {'0:3', '0:15'});
      expect(offline.outbox!.words.map((w) => w.word), ['apple', 'pear']);

      fake.offline = false;
      final outbox = await restart();
      expect(outbox.words.map((w) => w.word), ['apple', 'pear']);
      final online = StudyAccount(client, 'user', outbox: outbox);
      study = Study(online);
      expect((await reader()).marked, {'0:3', '0:15'});
      await online.sync();
      await online.sync();

      expect(fake.words.values.map((row) => row['word']), ['apple', 'pear']);
      expect(fake.calls, hasLength(1));
      expect(online.words.every((w) => w.needsTranslation), isTrue);
      expect(outbox.isEmpty, isTrue);
      expect((await restart()).isEmpty, isTrue);
    },
  );

  test('a failed sync keeps the queued words', () async {
    fake.offline = true;
    final account = StudyAccount(client, 'user', outbox: await restart());
    study = Study(account);
    await (await reader()).capture('apple', 'c0:1', 'An apple.');
    await expectLater(account.sync(), throwsA(anything));
    expect((await restart()).words, hasLength(1));
    expect(fake.words, isEmpty);
  });

  test('undo removes a queued word from the queue', () async {
    fake.offline = true;
    final account = StudyAccount(client, 'user', outbox: await restart());
    study = Study(account);
    final capture = await reader();
    await capture.capture('apple', 'c0:1', 'An apple.');
    expect(capture.canUndo, isTrue);
    await capture.undoLast();
    expect(capture.marked, isEmpty);
    expect((await restart()).isEmpty, isTrue);
    expect(messages, isEmpty);
  });

  test('reading progress is queued offline and newer progress wins', () async {
    fake.offline = true;
    final account = StudyAccount(client, 'user', outbox: await restart());
    final opened = DateTime.utc(2026, 12, 1);
    await account.saveProgress(
      ReadingProgress(bookKey: 'offline', chapter: 3, openedAt: opened),
    );
    expect(account.progressFor('offline')?.chapter, 3);
    expect((await restart()).progress.single.chapter, 3);

    fake.offline = false;
    await account.sync();
    expect(fake.progress, hasLength(1));
    expect((await restart()).isEmpty, isTrue);
  });

  test('every day read offline reaches the account', () async {
    fake.offline = true;
    for (final (chapter, day) in [(1, 1), (2, 2), (3, 2)]) {
      final account = StudyAccount(client, 'user', outbox: await restart());
      await account.saveProgress(
        ReadingProgress(
          bookKey: 'offline',
          chapter: chapter,
          openedAt: DateTime(2026, 12, day, 20),
        ),
      );
    }

    fake.offline = false;
    await StudyAccount(client, 'user', outbox: await restart()).sync();
    expect(fake.progress.single['chapter'], 3);
    expect(fake.progress.single['read_on'], ['2026-12-01', '2026-12-02']);
  });

  test(
    'a day read offline survives newer progress from another device',
    () async {
      final newer = ReadingProgress(
        bookKey: 'offline',
        chapter: 9,
        openedAt: DateTime(2026, 12, 5, 20),
      );
      fake.progress.add({...newer.toRow(), 'book_id': 'book-offline'});
      final online = StudyAccount(client, 'user', outbox: await restart());
      await online.load();
      fake.offline = true;
      final offline = StudyAccount(client, 'user', outbox: await restart());
      await offline.saveProgress(
        ReadingProgress(
          bookKey: 'offline',
          chapter: 2,
          openedAt: DateTime(2026, 12, 3, 20),
        ),
      );
      fake.offline = false;
      final restarted = StudyAccount(client, 'user', outbox: await restart());
      await restarted.load();
      await restarted.sync();
      expect(fake.progress.single['chapter'], 9);
      expect(fake.progress.single['read_on'], ['2026-12-03', '2026-12-05']);
      expect((await restart()).isEmpty, isTrue);
    },
  );

  test('queued words are translated once the account has them', () async {
    fake.offline = true;
    final offline = StudyAccount(client, 'user', outbox: await restart());
    study = Study(offline);
    await (await reader()).capture('apple', '0:3', 'An apple and a pear.');

    fake.offline = false;
    final online = StudyAccount(client, 'user', outbox: await restart());
    study = Study(
      online,
      translations: (words) => TranslationQueue(
        words,
        inContext: (batch) async => {
          for (final word in batch)
            word.captureKey: const ContextCard(
              translation: 'jabłko',
              lemma: 'apple',
              partOfSpeech: 'noun',
              useSentence: true,
            ),
        },
        translateWord: (word, from, to) async => 'jabłko',
      ),
    );
    await study.syncThenTranslate();
    expect(fake.words.values.single['translation'], 'jabłko');
    expect(online.words.single.hasTranslation, isTrue);
    expect(online.outbox!.isEmpty, isTrue);
  });

  test(
    'a word the server refuses is left out and the rest are saved',
    () async {
      fake.offline = true;
      final offline = StudyAccount(client, 'user', outbox: await restart());
      study = Study(offline);
      final capture = await reader();
      await capture.capture('apple', '0:3', 'An apple and a pear.');
      await capture.capture('pear', '0:15', 'An apple and a pear.');

      fake.offline = false;
      fake.refuse.add('pear');
      study = Study(
        StudyAccount(client, 'user', outbox: await restart()),
        translations: (words) => TranslationQueue(
          words,
          inContext: (_) async => {},
          translateWord: (_, _, _) async => 'jabłko',
        ),
      );
      await study.syncThenTranslate();
      expect(fake.words.values.map((row) => row['word']), ['apple']);
      expect(study.account.outbox!.isEmpty, isTrue);
      expect(study.syncProblem.value, contains('1 word'));
    },
  );

  test('a refused reading position does not hold back other books', () async {
    fake.offline = true;
    final offline = StudyAccount(client, 'user', outbox: await restart());
    await offline.saveProgress(const ReadingProgress(bookKey: 'bad'));
    await offline.saveProgress(const ReadingProgress(bookKey: 'good'));

    fake.offline = false;
    fake.refuse.add('bad');
    study = Study(StudyAccount(client, 'user', outbox: await restart()));
    await study.syncThenTranslate();
    expect(fake.progress.map((row) => row['book_key']), ['good']);
    expect((await restart()).isEmpty, isTrue);
    expect(study.syncProblem.value, contains('1 reading position'));
  });

  test(
    'a dropped position is reported even when the sync then fails',
    () async {
      fake.offline = true;
      final offline = StudyAccount(client, 'user', outbox: await restart());
      await offline.saveProgress(const ReadingProgress(bookKey: 'bad'));
      await offline.saveProgress(const ReadingProgress(bookKey: 'lost'));

      fake.offline = false;
      fake.refuse.add('bad');
      fake.unreachable.add('lost');
      study = Study(StudyAccount(client, 'user', outbox: await restart()));
      await study.syncThenTranslate();
      expect(study.syncProblem.value, contains('1 reading position'));
      expect((await restart()).progress.single.bookKey, 'lost');
    },
  );

  test('a reading position the server refuses is not queued', () async {
    fake.refuse.add('bad');
    final account = StudyAccount(client, 'user', outbox: await restart());
    await expectLater(
      account.saveProgress(const ReadingProgress(bookKey: 'bad')),
      throwsA(anything),
    );
    expect(account.outbox!.isEmpty, isTrue);
  });

  test('a capture the server refuses is reported, not queued', () async {
    final account = StudyAccount(client, 'user', outbox: await restart());
    await account.load();
    study = Study(account);
    fake.refuse.add('apple');
    final capture = await reader();
    await capture.capture('apple', '0:3', 'An apple and a pear.');
    expect(messages, ['Could not save the word.']);
    expect(account.outbox!.isEmpty, isTrue);
    expect(capture.marked, isEmpty);
  });

  test('failed translation leaves capture usable for the next word', () async {
    final account = StudyAccount.inMemory();
    study = Study(
      account,
      translations: (words) => TranslationQueue(
        words,
        inContext: (_) async => throw const SocketException('offline'),
        translateWord: (_, _, _) async =>
            throw const SocketException('offline'),
      ),
    );
    addTearDown(study.close);
    final capture = await reader();
    addTearDown(capture.dispose);
    await capture.capture('apple', '0:3', 'An apple and a pear.');
    await study.translations.flush();
    await capture.capture('pear', '0:15', 'An apple and a pear.');
    expect(messages, isEmpty);
    expect(capture.marked, {'0:3', '0:15'});
    expect(account.words.map((word) => word.word), ['apple', 'pear']);
    expect(account.words.every((word) => word.needsTranslation), isTrue);
  });

  test('an unreadable outbox file is set aside', () async {
    final file = File('${folder.path}/outbox/user.json');
    await file.parent.create(recursive: true);
    await file.writeAsString('{"words": 3}');
    final outbox = await restart();
    expect(outbox.isEmpty, isTrue);
    expect(File('${file.path}.unreadable').existsSync(), isTrue);
  });
}
