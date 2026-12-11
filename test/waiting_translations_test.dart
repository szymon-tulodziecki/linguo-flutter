import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:linguo/data/captured_word.dart';
import 'package:linguo/app/study_scope.dart';
import 'package:linguo/services/study.dart';
import 'package:linguo/services/study_account.dart';
import 'package:linguo/widgets/learning/waiting_translations.dart';

void main() {
  testWidgets('Learning shows waiting words only while there are some', (
    tester,
  ) async {
    final study = Study(StudyAccount.inMemory());
    final app = StudyScope(
      study: study,
      child: const MaterialApp(home: Scaffold(body: WaitingTranslations())),
    );
    await tester.pumpWidget(app);
    expect(find.text('Try again'), findsNothing);
    await study.account.edit(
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
