import 'package:flutter_test/flutter_test.dart';
import 'package:linguo/data/captured_word.dart';
import 'package:linguo/data/collection_options.dart';
import 'package:linguo/data/study_reminder.dart';

final now = DateTime(2026, 12, 17, 18);

CapturedWord word(
  String spelling, {
  String book = 'Moby Dick',
  Duration dueIn = Duration.zero,
  String? translation = 'x',
  int order = 0,
}) => CapturedWord(
  word: spelling,
  translation: translation,
  sentence: '',
  bookId: book,
  bookTitle: book,
  addedAt: DateTime(2026).add(Duration(minutes: order)),
  due: now.add(dueIn),
);

CollectionOptions sized(int size) => CollectionOptions(size: size);

void main() {
  test('points to the set with the most words due at the reminder time', () {
    final reminder = StudyReminder.at(now, [
      word('whale', book: 'Moby Dick'),
      word('sea', book: 'Moby Dick', dueIn: const Duration(days: 3)),
      word('river', book: 'Heart of Darkness'),
      word('boat', book: 'Heart of Darkness'),
    ], (_) => sized(20))!;
    expect(reminder.book, 'Heart of Darkness');
    expect(reminder.setTitle, 'Set 1');
    expect(reminder.dueWords, 2);
  });

  test('counts words that become due before the reminder', () {
    final reminder = StudyReminder.at(now.add(const Duration(days: 1)), [
      word('whale', dueIn: const Duration(hours: 20)),
      word('sea', dueIn: const Duration(days: 3)),
    ], (_) => sized(20))!;
    expect(reminder.dueWords, 1);
  });

  test('compares sets within one book', () {
    final reminder = StudyReminder.at(now, [
      word('whale', dueIn: const Duration(days: 3)),
      word('sea', order: 1, dueIn: const Duration(days: 3)),
      word('ship', order: 2),
      word('boat', order: 3),
    ], (_) => sized(2))!;
    expect(reminder.setTitle, 'Set 2');
    expect(reminder.dueWords, 2);
  });

  test('sends nothing when no word is due', () {
    expect(
      StudyReminder.at(now, [
        word('whale', dueIn: const Duration(days: 2)),
      ], (_) => sized(20)),
      isNull,
    );
  });

  test('ignores words still waiting for a translation', () {
    expect(
      StudyReminder.at(now, [
        word('whale', translation: null),
      ], (_) => sized(20)),
      isNull,
    );
  });

  test('the payload leads back to the same set', () {
    final words = [word('whale'), word('sea', order: 1)];
    final reminder = StudyReminder.at(now, words, (_) => sized(20))!;
    final set = StudyReminder.setOf(
      StudyReminder.target(reminder.payload)!,
      words,
      (_) => sized(20),
    )!;
    expect(set.title, reminder.setTitle);
    expect(set.words.map((w) => w.word), ['whale', 'sea']);
  });

  test('a malformed payload opens nothing', () {
    expect(StudyReminder.target(null), isNull);
    expect(StudyReminder.target('only-one-part'), isNull);
    expect(StudyReminder.target('\nset'), isNull);
    expect(StudyReminder.target('collection\n'), isNull);
  });
}
