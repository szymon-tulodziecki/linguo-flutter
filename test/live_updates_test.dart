import 'package:flutter_test/flutter_test.dart';
import 'package:linguo/data/captured_word.dart';
import 'package:linguo/data/reading_progress.dart';
import 'package:linguo/services/study_account.dart';
import 'package:linguo/services/study_live_updates.dart';

class CountingAccount extends StudyAccount {
  CountingAccount() : super.inMemory();
  int refreshes = 0;
  bool news = true;

  @override
  bool isNews(String table, Map<String, dynamic> row) => news;

  @override
  Future<void> refresh() async => refreshes++;
}

void main() {
  test('only changes the account has not seen count as news', () async {
    final account = StudyAccount.inMemory();
    await account.edit(
      (store, _) => store.add(
        CapturedWord(
          word: 'apple',
          sentence: '',
          addedAt: DateTime(2026),
          due: DateTime(2026),
        ),
      ),
    );
    expect(account.isNews('study_accounts', {'revision': 0}), isFalse);
    expect(account.isNews('study_accounts', {'revision': 4}), isTrue);
    expect(
      account.isNews('study_words', {'identity': 'x|en|pl|pear', 'version': 1}),
      isTrue,
    );
    const progress = ReadingProgress(bookKey: 'book', chapter: 2);
    await account.saveProgress(progress);
    expect(account.isNews('reading_progress', progress.toRow()), isFalse);
    expect(
      account.isNews('reading_progress', {...progress.toRow(), 'chapter': 3}),
      isTrue,
    );
    expect(account.isNews('other', {}), isFalse);
  });

  testWidgets('a burst of changes refreshes once, and old news is ignored', (
    tester,
  ) async {
    {
      final account = CountingAccount();
      var refreshed = 0;
      final live = StudyLiveUpdates(account, onRefreshed: () => refreshed++);
      for (var i = 0; i < 5; i++) {
        live.changed('study_words', {'version': i});
      }
      await tester.pump(const Duration(seconds: 2));
      expect(account.refreshes, 1);
      expect(refreshed, 1);

      account.news = false;
      live.changed('study_words', {});
      await tester.pump(const Duration(seconds: 2));
      expect(account.refreshes, 1);

      account.news = true;
      live.changed('study_words', {});
      await live.stop();
      await tester.pump(const Duration(seconds: 2));
      expect(account.refreshes, 1);
    }
  });
}
