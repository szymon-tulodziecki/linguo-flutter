import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:linguo/data/captured_word.dart';
import 'package:linguo/data/collection_options.dart';
import 'package:linguo/data/library_book.dart';
import 'package:linguo/data/word_collection.dart';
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
  test('existing preferences without e-ink stay in colour mode', () async {
    final dir = await Directory.systemTemp.createTemp('linguo-old-prefs-');
    addTearDown(() => dir.delete(recursive: true));
    final file = File('${dir.path}/settings.json');
    await file.writeAsString(
      '{"cardDesign":"celestial","retypeMistakes":false}',
    );
    final preferences = StudyPreferences(file: file);
    await preferences.load();
    expect(preferences.einkMode, isFalse);
    expect(preferences.cardDesign, 'celestial');
    expect(preferences.retypeMistakes, isFalse);
    preferences.dispose();
  });
  test(
    'card style, per-book sizes and set copies survive reload',
    () async {
      final dir = await Directory.systemTemp.createTemp('linguo-preferences-');
      addTearDown(() => dir.delete(recursive: true));
      final file = File('${dir.path}/settings.json');
      final preferences = StudyPreferences(file: file);
      final book = collectionOf('a', 2);
      final copied = SetCopy(id: 'batch-1', title: 'Set 1', words: [
        book.words.first.identity,
      ]);
      await Future.wait([
        preferences.setSize(book, 5),
        preferences.setDesign('celestial'),
        preferences.setEinkMode(true),
        preferences.setCompactInterface(true),
        preferences.duplicateSet(book, copied),
      ]);
      await preferences.setSize(book, 30);
      await preferences.setRetypeMistakes(false);
      final loaded = StudyPreferences(file: file);
      await loaded.load();
      expect(loaded.cardDesign, 'celestial');
      expect(loaded.retypeMistakes, isFalse);
      expect(loaded.einkMode, isTrue);
      expect(loaded.compactInterface, isTrue);
      expect(loaded.collection(book.id).size, 30);
      expect(loaded.collection('another book').size, 20);
      expect(
        loaded.collection(book.id).setsFor(book).last.words,
        [book.words.first.identity],
      );
      final restored = StudyPreferences(file: file);
      await restored.load();
      expect(restored.collection(book.id).size, 30);
      expect(restored.einkMode, isTrue);
      await restored.setEinkMode(false);
      final colour = StudyPreferences(file: file);
      await colour.load();
      expect(colour.einkMode, isFalse);
      expect(colour.compactInterface, isTrue);
      expect(colour.cardDesign, 'celestial');
      colour.dispose();
      preferences.dispose();
      loaded.dispose();
      restored.dispose();
    },
  );
  test(
    'invalid sizes are rejected and corrupt preferences are not overwritten',
    () async {
      final dir = await Directory.systemTemp.createTemp('linguo-bad-prefs-');
      addTearDown(() => dir.delete(recursive: true));
      final file = File('${dir.path}/settings.json');
      await file.writeAsString('invalid');
      final preferences = StudyPreferences(file: file);
      final book = collectionOf('a', 1);
      expect(() => preferences.setSize(book, 0), throwsArgumentError);
      await expectLater(preferences.setSize(book, 10), throwsFormatException);
      await expectLater(preferences.setEinkMode(true), throwsFormatException);
      expect(preferences.einkMode, isFalse);
      expect(await file.readAsString(), 'invalid');
      preferences.dispose();
    },
  );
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
      LibraryBook.fromJson(
        book.copyWith(readProgress: .42).toJson(),
        '/tmp',
      ).percentRead,
      42,
    );
    expect(book.copyWith(chapterCount: 10, lastChapter: 3).percentRead, 30);
  });
}
