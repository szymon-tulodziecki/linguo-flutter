import 'package:flutter_test/flutter_test.dart';
import 'package:linguo/data/captured_word.dart';
import 'package:linguo/data/library_book.dart';
import 'package:linguo/data/study_activity.dart';
import 'package:linguo/services/study_account.dart';

import 'support/fake_study_server.dart';

LibraryBook openedOn(DateTime day) => LibraryBook(
  id: 'book',
  title: 'Book',
  author: 'Author',
  fileName: 'book.epub',
  directory: '/tmp',
  chapterCount: 1,
  lastOpenedAt: day,
);

CapturedWord reviewedOn(String spelling, DateTime day) => CapturedWord(
  word: spelling,
  sentence: '',
  addedAt: DateTime(2026, 11, 10),
  due: day,
  lastReview: day,
  reps: 1,
);

void main() {
  test('a month separates reading from practice by local day', () {
    final days = ActivityHistory.latest(
      books: [openedOn(DateTime(2026, 11, 20, 8))],
      words: [reviewedOn('word', DateTime(2026, 11, 19, 21))],
    ).month(DateTime(2026, 11), null);
    expect(days, hasLength(30));
    expect((days[18].learned, days[18].read), (true, false));
    expect((days[19].learned, days[19].read), (false, true));
    expect(days.where((day) => day.learned || day.read), hasLength(2));
  });

  test('earlier days stay when a word and a book are opened again', () {
    final history =
        ActivityHistory.fromRow({
          'practised': {'2026-11-03': 12, '2026-11-19': 1},
          'read': ['2026-11-02'],
        }).and(
          ActivityHistory.latest(
            books: [openedOn(DateTime(2026, 11, 20))],
            words: [
              reviewedOn('a', DateTime(2026, 11, 19)),
              reviewedOn('b', DateTime(2026, 11, 19)),
            ],
          ),
        );
    expect(history.practised, {
      DateTime(2026, 11, 3): 12,
      DateTime(2026, 11, 19): 2,
    });
    expect(history.read, {DateTime(2026, 11, 2), DateTime(2026, 11, 20)});
  });

  test('the first day comes from the server, the books and the words', () {
    final server = ActivityHistory.fromRow({
      'practised': <String, dynamic>{},
      'read': <String>[],
      'firstRead': '2026-10-05',
      'firstPractised': DateTime(2026, 9, 30, 23, 30).toUtc().toIso8601String(),
    });
    expect(server.since, DateTime(2026, 9, 30));
    final words = [reviewedOn('a', DateTime(2026, 11, 19))];
    expect(
      ActivityHistory.latest(books: [], words: words).since,
      DateTime(2026, 11, 10),
    );
    expect(
      server.and(ActivityHistory.latest(books: [], words: words)).since,
      DateTime(2026, 9, 30),
    );
    expect(
      ActivityHistory.latest(
        books: [openedOn(DateTime(2026, 8, 2, 9))],
        words: words,
      ).since,
      DateTime(2026, 8, 2),
    );
    expect(ActivityHistory.latest(books: [], words: []).since, isNull);
  });

  test('a month is asked for by its local midnights', () async {
    final fake = FakeStudyServer()
      ..activity = {
        'practised': {'2026-12-03': 4},
        'read': ['2026-12-04'],
      };
    final client = await fake.start();
    addTearDown(client.dispose);
    addTearDown(fake.server.close);
    final history = await StudyAccount(
      client,
      'user',
    ).loadActivity(DateTime(2026, 12));
    final call = fake.activityCalls.single;
    final starts = (call['day_starts'] as List).cast<String>();
    expect(call['first_day'], '2026-12-01');
    expect(starts, hasLength(32));
    expect(DateTime.parse(starts.first).toLocal(), DateTime(2026, 12));
    expect(DateTime.parse(starts.last).toLocal(), DateTime(2027));
    expect(history.practised, {DateTime(2026, 12, 3): 4});
    expect(history.read, {DateTime(2026, 12, 4)});
  });
}
