import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:linguo/data/captured_word.dart';
import 'package:linguo/data/word_collection.dart';
import 'package:linguo/screens/set_editor_screen.dart';
import 'package:linguo/services/study_account.dart';
import 'package:linguo/services/study_preferences.dart';
import 'package:linguo/theme/app_theme.dart';
import 'package:linguo/app/study_scope.dart';
import 'package:linguo/services/study.dart';

Future<WordCollection> seed(List<String> words) async {
  study = Study(StudyAccount.inMemory());
  for (final (index, word) in words.indexed) {
    await study.account.edit(
      (store, _) => store.add(
        CapturedWord(
          word: word,
          translation: 'translation $word',
          sentence: '',
          bookId: 'book',
          bookTitle: 'Book',
          addedAt: DateTime(2026, 1, 1, 0, index),
          due: DateTime(2026),
        ),
      ),
    );
  }
  return WordCollection.group(study.account.words).single;
}

Future<void> open(WidgetTester tester, WordCollection collection) async {
  await tester.pumpWidget(
    StudyScope(
      study: study,
      child: MaterialApp(
        theme: buildAppTheme(eink: true),
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute<void>(
                builder: (_) =>
                    SetEditorScreen(collection: collection, setId: 'batch-1'),
              ),
            ),
            child: const Text('open'),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('open'));
  await tester.pumpAndSettle();
}

Future<void> remove(WidgetTester tester, int row) async {
  await tester.tap(find.byTooltip('Remove word').at(row));
  await tester.pumpAndSettle();
}

Future<void> undo(WidgetTester tester, int row) async {
  await tester.tap(find.text('Undo').at(row));
  await tester.pumpAndSettle();
}

late Study study;

void main() {
  setUp(() => study = Study(StudyAccount.inMemory()));
  for (final custom in [false, true]) {
    testWidgets(
      'removing a word keeps the ${custom ? 'custom' : 'automatic'} set open',
      (tester) async {
        final collection = await seed(['one', 'two', 'three']);
        if (custom) {
          await study.preferences.renameSet(collection, 'batch-1', 'Mine');
        }
        List<String> members() {
          final kept = WordCollection.group(study.account.words).single;
          final sets = study.preferences.collection(kept.id).setsFor(kept);
          return [for (final word in kept.select(sets.first.words)) word.word];
        }

        List<String> trashed() => [
          for (final word in study.account.removedWords) word.word,
        ];
        await open(tester, collection);
        await remove(tester, 0);
        await remove(tester, 0);

        expect(find.byType(SetEditorScreen), findsOneWidget);
        expect(find.byType(SnackBar), findsNothing);
        expect(find.text('Book · 1 word'), findsOneWidget);
        expect(find.text('Removed “one”'), findsOneWidget);
        expect(members(), ['three']);
        expect(trashed(), ['one', 'two']);

        await undo(tester, 1);
        expect(members(), ['two', 'three']);
        await undo(tester, 0);
        expect(members(), ['one', 'two', 'three']);
        expect(find.text('Undo'), findsNothing);
        expect(trashed(), isEmpty);
      },
    );
  }

  testWidgets('a word in another set leaves only this one', (tester) async {
    final collection = await seed(['one', 'two']);
    final first = study.preferences
        .collection(collection.id)
        .setsFor(collection)
        .first;
    await study.preferences.duplicateSet(collection, first);
    await open(tester, collection);
    await remove(tester, 0);
    expect(find.text('Removed “one”'), findsOneWidget);
    expect(study.account.removedWords, isEmpty);
    expect(study.account.words, hasLength(2));
    await undo(tester, 0);
    expect(find.text('Book · 2 words'), findsOneWidget);
  });

  testWidgets('removing a word leaves the other sets as they were', (
    tester,
  ) async {
    final collection = await seed([for (var i = 0; i < 25; i++) 'w${'x' * i}']);
    await open(tester, collection);
    await remove(tester, 0);
    final kept = WordCollection.group(study.account.words).single;
    final sets = study.preferences.collection(kept.id).setsFor(kept);
    expect([for (final set in sets) kept.select(set.words).length], [19, 5]);
  });

  testWidgets('removing the last word keeps the editor open with Undo', (
    tester,
  ) async {
    await open(tester, await seed(['one']));
    await remove(tester, 0);
    expect(find.byType(SetEditorScreen), findsOneWidget);
    expect(find.text('Book · 0 words'), findsOneWidget);
    await undo(tester, 0);
    expect(find.text('Book · 1 word'), findsOneWidget);
  });

  testWidgets('deleting the set from its menu closes the editor', (
    tester,
  ) async {
    await open(tester, await seed(['one', 'two']));
    await tester.tap(find.byTooltip('Set options'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete set'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Delete set'));
    for (var frame = 0; frame < 10; frame++) {
      await tester.pump(const Duration(milliseconds: 50));
      expect(find.text('This set is gone'), findsNothing);
    }
    await tester.pumpAndSettle();
    expect(find.byType(SetEditorScreen), findsNothing);
  });
}
