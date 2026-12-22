import 'package:flutter_test/flutter_test.dart';
import 'package:linguo/data/captured_word.dart';
import 'package:linguo/data/word_collection.dart';
import 'package:linguo/services/study.dart';
import 'package:linguo/services/study_account.dart';
import 'package:linguo/services/study_preferences.dart';

import 'support/fake_study_server.dart';

void main() {
  test('another device sees the trash and can restore from it', () async {
    final server = FakeStudyServer();
    final client = await server.start();
    addTearDown(() => server.server.close(force: true));
    Future<Study> device() async {
      final account = StudyAccount(client, 'me');
      await account.load();
      final study = Study(account);
      addTearDown(study.close);
      return study;
    }

    WordCollection bookOn(Study study) =>
        WordCollection.group(study.account.words).single;

    final phone = await device();
    await phone.account.edit((store, _) async {
      for (var i = 0; i < 25; i++) {
        await store.add(
          CapturedWord(
            word: 'word${'x' * i}',
            translation: 'y',
            sentence: '',
            bookTitle: 'Emma',
            addedAt: DateTime(2026, 12, 1, 0, i),
            due: DateTime(2026, 12),
          ),
        );
      }
    });
    await phone.words.trash(phone.account.words.last);
    await phone.preferences.deleteSet(bookOn(phone), 'batch-1');

    final tablet = await device();
    expect(tablet.account.words, hasLength(24));
    expect(tablet.preferences.removedSets.single.set.id, 'batch-1');
    await tablet.words.restore(tablet.account.removedWords.single);
    await tablet.preferences.restoreSet(bookOn(tablet), 'batch-1');

    await phone.account.refresh();
    expect(phone.account.words, hasLength(25));
    expect(phone.account.removedWords, isEmpty);
    expect(phone.preferences.removedSets, isEmpty);
  });
}
