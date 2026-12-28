import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:linguo/app/study_scope.dart';
import 'package:linguo/data/captured_word.dart';
import 'package:linguo/data/reading_progress.dart';
import 'package:linguo/services/study.dart';
import 'package:linguo/services/study_account.dart';

void main() {
  test('a closed study refuses to save or reload', () async {
    final study = Study(StudyAccount.inMemory())..close();
    await expectLater(
      study.words.add(
        CapturedWord(
          word: 'apple',
          sentence: '',
          addedAt: DateTime(2026),
          due: DateTime(2026),
        ),
      ),
      throwsStateError,
    );
    await expectLater(
      study.account.saveProgress(const ReadingProgress(bookKey: 'book')),
      throwsStateError,
    );
    await expectLater(study.account.load(), throwsStateError);
    await study.account.sync();
    expect(study.account.takeRefusals(), (words: 0, positions: 0));
  });

  testWidgets('pushed routes and dialogs see the session study', (
    tester,
  ) async {
    final study = Study(StudyAccount.inMemory());
    final seen = <Study>[];
    await tester.pumpWidget(
      StudyScope(
        study: study,
        child: MaterialApp(
          home: Builder(
            builder: (context) => TextButton(
              onPressed: () async {
                seen.add(StudyScope.of(context));
                await Navigator.push(
                  context,
                  MaterialPageRoute<void>(
                    builder: (route) {
                      seen.add(StudyScope.of(route));
                      return const SizedBox();
                    },
                  ),
                );
              },
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) {
            seen.add(StudyScope.of(context));
            return const SizedBox();
          },
        ),
      ),
    );
    expect(seen.take(2), everyElement(same(study)));
    expect(seen.last, same(Study.detached));
  });
}
