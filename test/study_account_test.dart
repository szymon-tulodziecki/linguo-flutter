import 'package:flutter_test/flutter_test.dart';
import 'package:linguo/data/captured_word.dart';
import 'package:linguo/data/word_collection.dart';
import 'package:linguo/services/study_account.dart';
import 'package:linguo/services/study_preferences.dart';

void main() {
  test('a failed edit publishes neither words nor preferences', () async {
    final account = StudyAccount.inMemory();
    final word = CapturedWord(
      word: 'read',
      sentence: '',
      addedAt: DateTime(2026),
      due: DateTime(2026),
    );
    await expectLater(
      account.edit<void>((store, settings) async {
        await store.add(word);
        await settings.setEinkMode(true);
        throw StateError('failed edit');
      }),
      throwsStateError,
    );
    expect(account.words, isEmpty);
    expect(account.preferences.einkMode, isFalse);
    await account.edit((store, _) => store.add(word));
    expect(account.words.single.identity, word.identity);
  });

  test(
    'resize regroups automatic sets and preserves renamed sets and copies',
    () async {
      final words = List.generate(
        45,
        (i) => CapturedWord(
          word: 'word$i',
          sentence: '',
          addedAt: DateTime(2026).add(Duration(seconds: i)),
          due: DateTime(2026),
        ),
      );
      final collection = WordCollection.group(words).single;
      final prefs = StudyPreferences();
      final firstSet = prefs
          .collection(collection.id)
          .setsFor(collection)
          .first;
      await prefs.duplicateSet(collection, firstSet);
      await prefs.renameSet(collection, 'batch-2', 'Keep these together');
      await prefs.setWordsPerSet(10, collection.words);
      final sets = prefs.collection(collection.id).setsFor(collection);
      expect(
        sets
            .where(
              (set) =>
                  set.title.startsWith('Set ') && set.id.startsWith('batch'),
            )
            .map((set) => set.words.length),
        [10, 10, 5],
      );
      expect(
        sets.singleWhere((set) => set.title == 'Keep these together').words,
        words.skip(20).take(20).map((w) => w.identity),
      );
      expect(sets.last.words, words.take(20).map((w) => w.identity));
    },
  );
}
