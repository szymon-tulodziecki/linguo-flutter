import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:linguo/data/captured_word.dart';
import 'package:linguo/data/library_book.dart';
import 'package:linguo/services/reader_highlight.dart';
import 'package:linguo/services/word_capture.dart';
import 'package:linguo/services/word_store.dart';

CapturedWord entry({
  String? anchor,
  String sentence = 'A skiff passed.',
  String book = 'one',
}) => CapturedWord(
  word: 'skiff',
  sentence: sentence,
  bookId: book,
  readerOccurrence: anchor,
  addedAt: DateTime(2026),
  due: DateTime(2026),
);

void main() {
  test(
    'new anchors roundtrip through disk, translation and review copies',
    () async {
      final dir = await Directory.systemTemp.createTemp('linguo-highlight-');
      addTearDown(() => dir.delete(recursive: true));
      final store = WordStore(File('${dir.path}/words.json'));
      await store.add(entry(anchor: '0:2'));
      var word = (await store.load()).single;
      await store.update(word, translation: 'łódka');
      word = (await store.load()).single;
      await store.update(word.copyWith(reps: 1, stability: 2));
      expect((await store.load()).single.readerOccurrence, '0:2');
      expect(
        ReaderHighlight.resolve((await store.load()).single, [
          'A skiff passed. Another skiff.',
        ]),
        '0:2',
      );
    },
  );
  test('legacy words recover only a unique sentence and word occurrence', () {
    expect(
      ReaderHighlight.resolve(entry(), ['A skiff passed. Another skiff.']),
      '0:2',
    );
    expect(
      ReaderHighlight.resolve(entry(), ['A skiff passed.', 'A skiff passed.']),
      isNull,
    );
    expect(
      ReaderHighlight.resolve(entry(sentence: 'skiff skiff'), ['skiff skiff']),
      isNull,
    );
    expect(
      ReaderHighlight.resolve(entry(sentence: ''), ['A skiff passed.']),
      isNull,
    );
    expect(
      ReaderHighlight.resolve(entry(anchor: '0:3'), ['A skiff passed.']),
      isNull,
    );
    expect(
      ReaderHighlight.resolve(entry(anchor: '9:2'), ['A skiff passed.']),
      isNull,
    );
  });
  test(
    'restored highlights are scoped to the book and not session undo history',
    () async {
      final capture = WordCapture(
        book: const LibraryBook(
          id: 'one',
          title: 'Book',
          author: '',
          fileName: '',
          directory: '',
          chapterCount: 1,
        ),
        loadWords: () async => [
          entry(anchor: '0:2'),
          entry(anchor: '0:23', book: 'other'),
        ],
        onMessage: (_) {},
      );
      await capture.load(chapters: ['A skiff passed. Another skiff.']);
      expect(capture.marked, {'0:2'});
      expect(capture.canUndo, isFalse);
      capture.dispose();
    },
  );
}
