import 'package:flutter_test/flutter_test.dart';

import 'package:linguo/data/captured_word.dart';
import 'package:linguo/data/library_book.dart';
import 'package:linguo/widgets/home/activity_calendar.dart';

void main() {
  test('recent activity separates reading from learning by local day', () {
    final now = DateTime(2026, 11, 20, 18);
    final days = recentActivity(
      now: now,
      books: [
        LibraryBook(
          id: 'book',
          title: 'Book',
          author: 'Author',
          fileName: 'book.epub',
          directory: '/tmp',
          chapterCount: 1,
          lastOpenedAt: DateTime(2026, 11, 20, 8),
        ),
      ],
      words: [
        CapturedWord(
          word: 'word',
          sentence: '',
          addedAt: DateTime(2026, 11, 10),
          due: now,
          lastReview: DateTime(2026, 11, 19, 21),
        ),
      ],
    );

    expect(days, hasLength(14));
    expect(days[12].date, DateTime(2026, 11, 19));
    expect(days[12].learned, isTrue);
    expect(days[12].read, isFalse);
    expect(days[13].date, DateTime(2026, 11, 20));
    expect(days[13].read, isTrue);
    expect(days[13].learned, isFalse);
  });
}
