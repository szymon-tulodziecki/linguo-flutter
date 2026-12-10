import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:linguo/data/captured_word.dart';
import 'package:linguo/services/study_account.dart';
import 'package:linguo/widgets/learning/waiting_translations.dart';

void main() {
  tearDown(() => activeStudy = StudyAccount.inMemory());

  testWidgets('Learning shows waiting words only while there are some', (
    tester,
  ) async {
    activeStudy = StudyAccount.inMemory();
    const app = MaterialApp(home: Scaffold(body: WaitingTranslations()));
    await tester.pumpWidget(app);
    expect(find.text('Try again'), findsNothing);
    await activeStudy.edit(
      (store, _) => store.add(
        CapturedWord(
          word: 'queen',
          sentence: '',
          addedAt: DateTime(2026),
          due: DateTime(2026),
        ),
      ),
    );
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(app);
    expect(find.text('1 word waiting for translation'), findsOneWidget);
    expect(find.text('Try again'), findsOneWidget);
  });
}
