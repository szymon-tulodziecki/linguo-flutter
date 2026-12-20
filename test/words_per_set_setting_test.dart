import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:linguo/app/study_scope.dart';
import 'package:linguo/data/captured_word.dart';
import 'package:linguo/data/word_collection.dart';
import 'package:linguo/services/study.dart';
import 'package:linguo/services/study_account.dart';
import 'package:linguo/services/study_preferences.dart';
import 'package:linguo/theme/app_theme.dart';
import 'package:linguo/widgets/words_per_set_setting.dart';

List<CapturedWord> wordsOf(String book, int count) => [
  for (var i = 0; i < count; i++)
    CapturedWord(
      word: 'word${'x' * i}',
      translation: 'y',
      sentence: '',
      bookId: book,
      bookTitle: book,
      addedAt: DateTime(2026, 1, 1, 0, i),
      due: DateTime(2026),
    ),
];

List<int> setLengths(Study study, String book) {
  final collection = WordCollection.group(study.account.words)
      .singleWhere((item) => item.title == book);
  return [
    for (final set
        in study.preferences.collection(collection.id).setsFor(collection))
      set.words.length,
  ];
}

Future<Study> openDialog(WidgetTester tester) async {
  final study = Study(StudyAccount.inMemory());
  addTearDown(study.close);
  await study.account.edit((store, _) async {
    for (final word in [...wordsOf('Emma', 25), ...wordsOf('Dune', 12)]) {
      await store.add(word);
    }
  });
  await tester.pumpWidget(
    StudyScope(
      study: study,
      child: MaterialApp(
        theme: buildAppTheme(),
        home: Scaffold(
          body: ListenableBuilder(
            listenable: study.preferences,
            builder: (_, _) =>
                WordsPerSetSetting(preferences: study.preferences),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('Words per set'));
  await tester.pumpAndSettle();
  return study;
}

void main() {
  testWidgets('lists every size and marks the current one', (tester) async {
    await openDialog(tester);
    expect(find.byType(SimpleDialogOption), findsNWidgets(6));
    expect(
      find.descendant(
        of: find.widgetWithText(SimpleDialogOption, '20 words'),
        matching: find.byIcon(Icons.check),
      ),
      findsOneWidget,
    );
    expect(find.byIcon(Icons.check), findsOneWidget);
  });

  testWidgets('one choice resizes the sets of every book', (tester) async {
    final study = await openDialog(tester);
    final emma = WordCollection.group(study.account.words)
        .singleWhere((item) => item.title == 'Emma');
    await study.preferences.learnSet(emma, 'batch-2');
    expect(setLengths(study, 'Emma'), [20, 5]);
    await tester.tap(find.text('10 words'));
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    await tester.pumpAndSettle();
    expect(find.byType(SimpleDialog), findsNothing);
    expect(find.textContaining('10, in every book'), findsOneWidget);
    expect(setLengths(study, 'Emma'), [10, 10, 5]);
    expect(setLengths(study, 'Dune'), [10, 2]);
    final current = study.preferences.path(study.account.words).current!;
    expect(current.set.title, 'Set 3');
    final restored = StudyPreferences()..restore(study.preferences.toJson());
    addTearDown(restored.dispose);
    expect(restored.wordsPerSet, 10);
    expect(restored.collection(emma.id).size, 10);
  });

  testWidgets('dismissing keeps the size', (tester) async {
    final study = await openDialog(tester);
    await tester.tapAt(const Offset(5, 5));
    await tester.pumpAndSettle();
    expect(find.byType(SimpleDialog), findsNothing);
    expect(study.preferences.wordsPerSet, 20);
  });
}
