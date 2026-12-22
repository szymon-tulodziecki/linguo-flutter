import 'package:flutter_test/flutter_test.dart';
import 'package:linguo/screens/dictionary_tab.dart';
import 'package:linguo/screens/sets_screen.dart';
import 'package:linguo/screens/trash_screen.dart';
import 'package:linguo/services/study.dart';
import 'package:linguo/services/study_account.dart';
import 'package:material_ui/material_ui.dart';

import '../integration_test/support.dart';
import 'trash_test.dart' show captured;

void main() {
  late Study study;

  Future<void> fill(StudyAccount account, int count) async {
    study = Study(account);
    addTearDown(study.close);
    await study.account.edit((store, _) async {
      for (final word in captured(count)) {
        await store.add(word);
      }
    });
  }

  for (final eink in [false, true]) {
    for (final scale in [1.0, 1.6]) {
      testWidgets('restoring on a small phone, e-ink $eink, text $scale', (
        tester,
      ) async {
        const size = Size(360, 740);
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        await fill(StudyAccount.inMemory(), 1);
        await study.words.trash(study.account.words.single);
        await tester.pumpWidget(
          themed(
            MediaQuery(
              data: MediaQueryData(
                size: size,
                textScaler: TextScaler.linear(scale),
              ),
              child: Scaffold(
                body: SetsScreen(
                  onOpenLibrary: () {},
                  loadBooks: () async => const [],
                ),
              ),
            ),
            eink: eink,
            study: study,
          ),
        );
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.text('Trash'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Trash'));
        await tester.pumpAndSettle();
        expect(find.byType(TrashScreen), findsOneWidget);
        expect(find.textContaining('7 days left'), findsOneWidget);
        await tester.tap(find.text('Restore'));
        await tester.pumpAndSettle();
        expect(find.text('The trash is empty'), findsOneWidget);
        expect(study.account.words, hasLength(1));
        expect(tester.takeException(), isNull);
      });
    }
  }

  testWidgets('empty Sets hide the trash when nothing is in it', (
    tester,
  ) async {
    await fill(StudyAccount.inMemory(), 1);
    await study.words.removeCollection(
      study.account.words.single.collectionKey,
    );
    await tester.pumpWidget(
      themed(
        Scaffold(
          body: SetsScreen(
            onOpenLibrary: () {},
            loadBooks: () async => const [],
          ),
        ),
        eink: false,
        study: study,
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Trash'), findsNothing);
  });

  testWidgets('the menu in Sets opens Words and Trash', (tester) async {
    await fill(StudyAccount.inMemory(), 1);
    await tester.pumpWidget(
      themed(
        Scaffold(
          body: SetsScreen(
            onOpenLibrary: () {},
            loadBooks: () async => const [],
          ),
        ),
        eink: false,
        study: study,
      ),
    );
    await tester.pumpAndSettle();
    for (final (label, screen) in [
      ('Words', DictionaryTab),
      ('Trash', TrashScreen),
    ]) {
      expect(find.text(label), findsNothing);
      await tester.tap(find.byTooltip('Sort, words and trash'));
      await tester.pumpAndSettle();
      await tester.tap(find.text(label));
      await tester.pumpAndSettle();
      expect(find.byType(screen), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();
    }
  });

  testWidgets('Words moves a word to the trash on a low screen', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(740, 360);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await fill(StudyAccount.inMemory(), 1);
    await tester.pumpWidget(
      themed(const DictionaryTab(), eink: false, study: study),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('word'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Remove word'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Remove word'));
    await tester.pumpAndSettle();
    expect(study.account.removedWords, hasLength(1));
    expect(find.textContaining('Moved to the trash'), findsOneWidget);
  });
}
