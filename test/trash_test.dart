import 'package:flutter_test/flutter_test.dart';
import 'package:linguo/data/captured_word.dart';
import 'package:linguo/data/collection_options.dart';
import 'package:linguo/data/review_mode.dart';
import 'package:linguo/data/trash.dart';
import 'package:linguo/data/word_collection.dart';
import 'package:linguo/screens/dictionary_tab.dart';
import 'package:linguo/screens/sets_screen.dart';
import 'package:linguo/screens/trash_screen.dart';
import 'package:linguo/services/review_scheduler.dart';
import 'package:linguo/services/study.dart';
import 'package:linguo/services/study_account.dart';
import 'package:linguo/services/study_preferences.dart';
import 'package:material_ui/material_ui.dart';

import '../integration_test/support.dart';

List<CapturedWord> captured(int count) => [
  for (var i = 0; i < count; i++)
    CapturedWord(
      word: 'word${'x' * i}',
      translation: 'słowo${'y' * i}',
      sentence: '',
      bookTitle: 'Moby-Dick',
      addedAt: DateTime(2026, 12, 1, 0, i),
      due: DateTime(2026, 12),
    ),
];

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

  WordCollection book() => WordCollection.group(study.account.words).single;
  List<SetCopy> sets() =>
      study.preferences.collection(book().id).setsFor(book());
  List<TrashItem> trash({DateTime? now}) => trashOf(
    words: study.account.words,
    removedWords: study.account.removedWords,
    removedSets: study.preferences.removedSets,
    now: now ?? DateTime.now(),
  );
  Set<String> scheduled() {
    final path = study.preferences.path(study.account.words);
    return {
      for (final word in [...path.started, ...path.fresh]) word.word,
    };
  }

  group('words', () {
    test(
      'a removed word leaves Scheduled and returns with its history',
      () async {
        await fill(StudyAccount.inMemory(), 25);
        final word = study.account.words[3];
        await study.words.saveReview(
          ReviewScheduler.grade(word, true),
          ReviewMode.quiz,
        );
        final before = [for (final set in sets()) set.words];

        await study.words.trash(word);
        expect(study.account.words, hasLength(24));
        expect(scheduled(), isNot(contains(word.word)));
        expect(trash().single.title, word.word);

        await study.words.restore(study.account.removedWords.single);
        expect(trash(), isEmpty);
        expect(scheduled(), contains(word.word));
        expect([for (final set in sets()) set.words], before);
        expect(
          study.account.words.singleWhere((w) => w.word == word.word).reps,
          1,
        );
      },
    );

    test('saving a removed word again restores it', () async {
      await fill(StudyAccount.inMemory(), 3);
      final word = study.account.words.first;
      await study.words.saveReview(
        ReviewScheduler.grade(word, true),
        ReviewMode.quiz,
      );
      await study.words.trash(word);
      expect(await study.words.add(word), isTrue);
      expect(study.account.removedWords, isEmpty);
      expect(study.account.words.first.reps, 1);
    });

    test('undoing a capture deletes only a word never practised', () async {
      await fill(StudyAccount.inMemory(), 2);
      final [fresh, practised] = study.account.words;
      await study.words.saveReview(
        ReviewScheduler.grade(practised, true),
        ReviewMode.quiz,
      );
      await study.words.undoCapture(fresh);
      await study.words.undoCapture(practised);
      expect(study.account.words, isEmpty);
      expect(study.account.removedWords.single.word, practised.word);
    });
  });

  group('sets', () {
    test('a restored set comes back to its place with its words', () async {
      await fill(StudyAccount.inMemory(), 45);
      final before = sets();
      await study.preferences.deleteSet(book(), 'batch-1');
      expect(scheduled(), hasLength(25));
      expect(study.account.words, hasLength(45));
      expect(
        trash().single.detail(DateTime.now()),
        contains('Set of 20 words'),
      );

      await study.preferences.restoreSet(book(), 'batch-1');
      expect(trash(), isEmpty);
      expect(scheduled(), hasLength(45));
      expect(
        [for (final set in sets()) set.id],
        [for (final set in before) set.id],
      );
      expect(sets().first.words, before.first.words);
    });

    test('a new set never takes the id of a set in the trash', () async {
      await fill(StudyAccount.inMemory(), 20);
      await study.preferences.deleteSet(book(), 'batch-1');
      await study.words.add(
        CapturedWord(
          word: 'later',
          translation: 'później',
          sentence: '',
          bookTitle: 'Moby-Dick',
          addedAt: DateTime(2026, 12, 2),
          due: DateTime(2026, 12, 2),
        ),
      );
      expect(sets().single.id, 'batch-2');
      await study.preferences.setWordsPerSet(10, study.account.words);
      expect(sets().map((set) => set.id), isNot(contains('batch-1')));
      await study.preferences.restoreSet(book(), 'batch-1');
      expect(sets(), hasLength(2));
    });
  });

  test('the trash counts days down and drops what is older', () async {
    await fill(StudyAccount.inMemory(), 2);
    await study.words.trash(study.account.words.first);
    final now = DateTime.now();
    expect(trash().single.daysLeft(now), 7);
    expect(trash(now: now.add(const Duration(days: 6))), hasLength(1));
    expect(trash(now: now.add(const Duration(days: 8))), isEmpty);
  });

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
