import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:linguo/data/captured_word.dart';
import 'package:linguo/data/library_book.dart';
import 'package:linguo/services/word_capture.dart';
import 'package:linguo/services/word_store.dart';
import 'package:linguo/services/word_tap_sequence.dart';
import 'package:linguo/services/study.dart';
import 'package:linguo/services/study_account.dart';

const book = LibraryBook(
  id: 'undo',
  title: 'Book',
  author: '',
  fileName: '',
  directory: '/tmp',
  chapterCount: 1,
);

void main() {
  testWidgets(
    'three taps must match, be close together, and survive no cancellation',
    (tester) async {
      final taps = WordTapSequence();
      expect(taps.tap('a'), isFalse);
      expect(taps.tap('a'), isFalse);
      expect(taps.tap('b'), isFalse);
      expect(taps.tap('b'), isFalse);
      await tester.pump(const Duration(milliseconds: 451));
      expect(taps.tap('b'), isFalse);
      expect(taps.tap('b'), isFalse);
      taps.reset();
      expect(taps.tap('b'), isFalse);
      expect(taps.tap('b'), isFalse);
      expect(taps.tap('b'), isTrue);
      taps.reset();
    },
  );

  test(
    'undo removes only a new occurrence and permits saving it again',
    () async {
      final saved = <CapturedWord>[];
      final capture = WordCapture(
        study: Study(StudyAccount.inMemory()),
        book: book,
        onMessage: (_) {},
        saveWord: (w) async => saved.add(w),
        removeWord: (w) async =>
            saved.removeWhere((x) => x.identity == w.identity),
      );
      await capture.capture('word!', 'one', 'word!');
      await capture.capture('WORD', 'two', 'WORD');
      await capture.undo('two');
      expect(saved, hasLength(1));
      expect(capture.marked, {'one'});
      await capture.undoLast();
      expect(saved, isEmpty);
      expect(capture.marked, isEmpty);
      expect(capture.canUndo, isFalse);
      await capture.toggle('word', 'one', 'word');
      expect(saved, hasLength(1));
      await capture.toggle('word', 'one', 'word');
      expect(saved, isEmpty);
      capture.dispose();
    },
  );

  test(
    'failed undo retains highlight and dictionary entry for retry',
    () async {
      final messages = <String>[];
      final capture = WordCapture(
        study: Study(StudyAccount.inMemory()),
        book: book,
        onMessage: messages.add,
        saveWord: (_) async {},
        removeWord: (_) async => throw const FileSystemException('full'),
      );
      await capture.capture('word', 'one', 'word');
      await capture.undoLast();
      expect(capture.marked, {'one'});
      expect(capture.canUndo, isTrue);
      expect(messages, hasLength(1));
      capture.dispose();
    },
  );

  test('concurrent undo and re-taps never duplicate the saved word', () async {
    final removal = Completer<void>();
    var count = 0;
    final capture = WordCapture(
      study: Study(StudyAccount.inMemory()),
      book: book,
      onMessage: (_) {},
      saveWord: (_) async => count++,
      removeWord: (_) async {
        await removal.future;
        count--;
      },
    );
    await capture.capture('word', 'one', 'word');
    final undo = capture.undoLast();
    await capture.toggle('word', 'one', 'word');
    await capture.capture('word', 'two', 'word');
    removal.complete();
    await undo;
    expect(count, 0);
    expect(capture.marked, isEmpty);
    capture.dispose();
  });

  test(
    'late translation does not resurrect a word removed from storage',
    () async {
      final store = WordStore([]);
      final word = CapturedWord(
        word: 'word',
        sentence: '',
        addedAt: DateTime(2026),
        due: DateTime(2026),
      );
      await store.add(word);
      await store.remove(word);
      await store.update(word, translation: 'słowo');
      expect(await store.load(), isEmpty);
    },
  );
}
