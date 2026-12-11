import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:linguo/app/study_scope.dart';
import 'package:linguo/app/study_session.dart';
import 'package:linguo/data/captured_word.dart';
import 'package:linguo/services/study.dart';
import 'package:linguo/services/study_account.dart';

class UnreachableAccount extends StudyAccount {
  UnreachableAccount() : super.inMemory();

  @override
  Future<void> load() async => throw StateError('offline');
}

CapturedWord apple() => CapturedWord(
  word: 'apple',
  sentence: '',
  addedAt: DateTime(2026),
  due: DateTime(2026),
);

void main() {
  late List<Study> seen;

  Widget session(Future<StudyAccount> Function(String?) openAccount) =>
      StudySession(
        userId: null,
        openAccount: openAccount,
        child: Builder(
          builder: (context) {
            seen.add(StudyScope.of(context));
            return const Directionality(
              textDirection: TextDirection.ltr,
              child: Text('app'),
            );
          },
        ),
      );

  setUp(() => seen = []);

  testWidgets('the app gets the session study, not the detached one', (
    tester,
  ) async {
    final account = StudyAccount.inMemory();
    await tester.pumpWidget(session((_) async => account));
    await tester.pumpAndSettle();

    expect(find.text('app'), findsOneWidget);
    expect(seen, isNotEmpty);
    expect(seen.last.account, same(account));
    expect(seen, everyElement(isNot(same(Study.detached))));
  });

  testWidgets('retry gives the app a new, open study', (tester) async {
    final accounts = [UnreachableAccount(), StudyAccount.inMemory()];
    await tester.pumpWidget(session((_) async => accounts.removeAt(0)));
    await tester.pumpAndSettle();
    expect(find.text('Could not load study data.'), findsOneWidget);

    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();

    expect(find.text('app'), findsOneWidget);
    final study = seen.last;
    expect(study.account, isNot(isA<UnreachableAccount>()));
    await tester.runAsync(() => study.words.add(apple()));
    expect(study.account.words.single.word, 'apple');
  });
}
