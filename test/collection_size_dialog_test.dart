import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:linguo/app/study_scope.dart';
import 'package:linguo/data/captured_word.dart';
import 'package:linguo/data/word_collection.dart';
import 'package:linguo/services/study.dart';
import 'package:linguo/services/study_account.dart';
import 'package:linguo/theme/app_theme.dart';
import 'package:linguo/widgets/sets/collection_size_dialog.dart';

final collection = WordCollection(
  id: 'book',
  title: 'A book',
  words: [
    for (final spelling in ['apple', 'pear', 'plum'])
      CapturedWord(
        word: spelling,
        sentence: '',
        bookId: 'book',
        bookTitle: 'A book',
        targetLanguage: 'pl',
        addedAt: DateTime(2026),
        due: DateTime(2026),
      ),
  ],
);

Future<Study> openDialog(WidgetTester tester) async {
  final study = Study(StudyAccount.inMemory());
  await tester.pumpWidget(
    StudyScope(
      study: study,
      child: MaterialApp(
        theme: buildAppTheme(),
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => chooseCollectionSize(context, collection),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('open'));
  await tester.pumpAndSettle();
  return study;
}

void main() {
  testWidgets('lists every size and marks the current one', (tester) async {
    final study = await openDialog(tester);
    final current = study.preferences.collection(collection.id).size;
    expect(find.text('Words per set'), findsOneWidget);
    expect(find.text('5 words'), findsOneWidget);
    expect(find.text('50 words'), findsOneWidget);
    expect(
      find.descendant(
        of: find.widgetWithText(SimpleDialogOption, '$current words'),
        matching: find.byIcon(Icons.check),
      ),
      findsOneWidget,
    );
    expect(find.byIcon(Icons.check), findsOneWidget);
  });

  testWidgets('choosing a size saves it', (tester) async {
    final study = await openDialog(tester);
    await tester.tap(find.text('10 words'));
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    await tester.pumpAndSettle();
    expect(find.text('Words per set'), findsNothing);
    expect(study.preferences.collection(collection.id).size, 10);
  });

  testWidgets('dismissing keeps the size', (tester) async {
    final study = await openDialog(tester);
    final before = study.preferences.collection(collection.id).size;
    await tester.tapAt(const Offset(5, 5));
    await tester.pumpAndSettle();
    expect(find.text('Words per set'), findsNothing);
    expect(study.preferences.collection(collection.id).size, before);
  });
}
