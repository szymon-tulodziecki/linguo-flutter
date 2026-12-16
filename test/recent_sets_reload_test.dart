import 'package:flutter_test/flutter_test.dart';
import 'package:linguo/app/study_scope.dart';
import 'package:linguo/data/captured_word.dart';
import 'package:linguo/screens/flashcards_tab.dart';
import 'package:linguo/screens/study_launcher.dart';
import 'package:linguo/services/study.dart';
import 'package:linguo/services/study_account.dart';
import 'package:linguo/theme/app_theme.dart';
import 'package:linguo/widgets/learning/study_mode_tile.dart';
import 'package:material_ui/material_ui.dart';

CapturedWord _word() => CapturedWord(
  word: 'lantern',
  translation: 'latarnia',
  sentence: '',
  bookId: 'book',
  bookTitle: 'The Lantern Keeper',
  addedAt: DateTime(2026),
  due: DateTime(2026),
);

Future<Study> _open(WidgetTester tester) async {
  tester.view.physicalSize = const Size(412, 1600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final study = Study(StudyAccount.inMemory());
  addTearDown(study.close);
  await tester.pumpWidget(
    StudyScope(
      study: study,
      child: MaterialApp(
        theme: buildAppTheme(),
        home: Scaffold(body: FlashcardsTab(loadBooks: () async => const [])),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return study;
}

void main() {
  testWidgets('recent sets show a word saved while Learning is open', (
    tester,
  ) async {
    final study = await _open(tester);
    expect(find.text('Open library'), findsOneWidget);
    await study.words.add(_word());
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('Open library'), findsNothing);
  });

  testWidgets('the set picker shows a word saved while it is open', (
    tester,
  ) async {
    final study = await _open(tester);
    await tester.tap(
      find.byWidgetPredicate(
        (w) => w is StudyModeTile && w.mode == StudyMode.quiz,
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Nothing to practise yet.'), findsOneWidget);
    await study.words.add(_word());
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('Nothing to practise yet.'), findsNothing);
  });
}
