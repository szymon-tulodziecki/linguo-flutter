import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:linguo/data/captured_word.dart';
import 'package:linguo/data/library_book.dart';
import 'package:linguo/services/word_capture.dart';
import 'package:linguo/services/word_store.dart';
import 'package:linguo/utils/word_text.dart';
import 'package:linguo/services/language_settings.dart';
import 'package:linguo/services/translation_service.dart';

void main() {
  test('language metadata resolves aliases and unchanged translations require review', () async {
    expect(LanguageSettings.resolveSource('auto', 'deu'), 'de');
    expect(LanguageSettings.resolveSource('auto', ' EN-us '), 'en');
    expect(LanguageSettings.resolveSource('auto', 'pol'), 'pl');
    expect(LanguageSettings.resolveSource('fr', 'eng'), 'fr');
    await expectLater(
      LanguageSettings.save(from: 'auto', to: 'en', bookLanguage: 'eng'),
      throwsFormatException,
    );
    expect(
      () => TranslationService.validateTranslation('book', ' BOOK '),
      throwsFormatException,
    );
    expect(
      () => TranslationService.validateTranslation('book', 'książka'),
      returnsNormally,
    );
    expect(
      CapturedWord(
        word: 'book',
        sentence: '',
        translation: 'book',
        sourceLanguage: 'en',
        targetLanguage: 'en',
        addedAt: DateTime.now(),
        due: DateTime.now(),
      ).hasTranslation,
      isFalse,
    );
  });
  test(
    'normalises spelling without losing accents, compounds or apostrophes',
    () {
      for (final (input, expected) in [
        (' Word! ', 'word'),
        ('“ŁÓDKA,”', 'łódka'),
        ("DON’T", "don't"),
        ('Mother-in-law.', 'mother-in-law'),
        ('日本語。', '日本語'),
        ('cafe\u0301!', 'cafe\u0301'),
      ]) {
        expect(WordText.normalize(input), expected);
        expect(WordText.isValid(input), isTrue);
      }
      for (final invalid in [
        '',
        '!!!',
        '123',
        'two words',
        'a/b',
        'word!next',
      ]) {
        expect(WordText.isValid(invalid), isFalse);
      }
      expect(
        WordText.tokens.allMatches('Word!next “Café,”').map((m) => m.group(0)),
        ['Word', 'next', 'Café'],
      );
    },
  );
  test(
    'reader quietly deduplicates cleaned words; errors remain visible',
    () async {
      final saved = <CapturedWord>[];
      final messages = <String>[];
      const book = LibraryBook(
        id: 'book',
        title: 'Book',
        author: 'A',
        fileName: 'b.epub',
        directory: '/tmp',
        chapterCount: 1,
      );
      final capture = WordCapture(
        book: book,
        onMessage: messages.add,
        saveWord: (w) async => saved.add(w),
      );
      await capture.capture('Word!', 'one', 'Word!');
      await capture.capture('WORD,', 'two', 'WORD,');
      await capture.capture('123', 'three', '123');
      expect(saved.map((w) => w.word), ['word']);
      expect(messages, isEmpty);
      expect(capture.marked, {'one'});
      capture.dispose();
      final failed = WordCapture(
        book: book,
        onMessage: messages.add,
        saveWord: (_) async => throw const FileSystemException('disk full'),
      );
      await failed.capture('word', 'four', 'word');
      expect(messages, hasLength(1));
      expect(failed.marked, isEmpty);
      failed.dispose();
    },
  );
  test(
    'storage enforces validation and cleans legacy spelling on read',
    () async {
      final dir = await Directory.systemTemp.createTemp(
        'linguo-normalization-',
      );
      addTearDown(() => dir.delete(recursive: true));
      final store = WordStore(File('${dir.path}/words.json'));
      CapturedWord word(String text) => CapturedWord(
        word: text,
        sentence: '',
        addedAt: DateTime.now(),
        due: DateTime.now(),
      );
      expect(await store.add(word('Word!')), isTrue);
      expect(await store.add(word('WORD')), isFalse);
      await expectLater(store.add(word('two words')), throwsFormatException);
      expect((await store.load()).single.word, 'word');
      expect(CapturedWord.fromJson({'word': '“Skiff!”'}).word, 'skiff');
      expect(
        CapturedWord.fromJson({'word': '“Skiff!”'}).toJson()['word'],
        'skiff',
      );
    },
  );
}
