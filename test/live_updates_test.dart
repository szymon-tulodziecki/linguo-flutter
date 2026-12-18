import 'package:flutter_test/flutter_test.dart';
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
  test('a newer revision is news', () {
    final account = StudyAccount.inMemory();
    expect(account.isNews('profiles', {'revision': 0}), isFalse);
    expect(account.isNews('profiles', {'revision': 4}), isTrue);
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
        live.changed('words', {'version': i});
      }
      await tester.pump(const Duration(seconds: 2));
      expect(account.refreshes, 1);
      expect(refreshed, 1);

      account.news = false;
      live.changed('words', {});
      await tester.pump(const Duration(seconds: 2));
      expect(account.refreshes, 1);

      account.news = true;
      live.changed('words', {});
      await live.stop();
      await tester.pump(const Duration(seconds: 2));
      expect(account.refreshes, 1);
    }
  });
}
