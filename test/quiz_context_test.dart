import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:linguo/data/captured_word.dart';
import 'package:linguo/data/quiz_question.dart';
import 'package:linguo/screens/quiz_screen.dart';
import 'package:linguo/services/study_account.dart';
import 'package:linguo/theme/app_theme.dart';
import 'package:linguo/app/study_scope.dart';
import 'package:linguo/services/study.dart';

CapturedWord word(
  String spelling,
  String translation, {
  String? part,
  String? lemma,
  String sentence = '',
  String? studySentence,
}) => CapturedWord(
  word: spelling,
  translation: translation,
  partOfSpeech: part,
  lemma: lemma,
  sentence: sentence,
  studySentence: studySentence,
  addedAt: DateTime(2026),
  due: DateTime(2026),
);

late Study study;

void main() {
  setUp(() => study = Study(StudyAccount.inMemory()));
  test('wrong options share the part of speech when enough words do', () {
    final card = word('go', 'iść', part: 'verb', lemma: 'go');
    final words = [
      card,
      word('went', 'pójść', part: 'verb', lemma: 'go'),
      word('run', 'biec', part: 'verb'),
      word('see', 'widzieć', part: 'verb'),
      word('eat', 'jeść', part: 'verb'),
      word('queen', 'królowa', part: 'noun'),
      word('river', 'rzeka', part: 'noun'),
    ];
    for (var seed = 0; seed < 20; seed++) {
      expect(quizOptions(card, words, Random(seed)).toSet(), {
        'go',
        'run',
        'see',
        'eat',
      });
    }
    expect(
      quizOptions(words[5], words, Random(1)),
      containsAll(['queen', 'river']),
    );
  });

  test('a word with the same translation is not a wrong option', () {
    final big = word('big', 'duży');
    final words = [big, word('large', 'duży'), word('small', 'mały')];
    expect(quizOptions(big, words, Random(1)).toSet(), {'big', 'small'});
  });

  test('a synonym is the last choice for a wrong option', () {
    final go = word('go', 'iść', lemma: 'go');
    final words = [go, word('went', 'szedł', lemma: 'go'), word('walk', 'iść')];
    expect(quizOptions(go, words, Random(1)).toSet(), {'go', 'went'});
  });

  test('a quiz needs two different translations for every word', () {
    final big = word('big', 'duży');
    final large = word('large', 'duży ');
    expect(quizFits([big, large]), isFalse);
    expect(quizFits([big]), isFalse);
    expect(quizFits([big, large, word('small', 'mały')]), isTrue);
    expect(quizFits([big, word('small', '')]), isFalse);
  });

  test('forms of one word are offered when nothing else is left', () {
    final went = word('went', 'iść', lemma: 'go');
    final goes = word('goes', 'chodzić', lemma: 'go');
    expect(quizOptions(went, [went, goes], Random(1)).toSet(), {
      'went',
      'goes',
    });
  });

  testWidgets('the answer reveals the book sentence', (tester) async {
    const quote = 'They went home.';
    final went = word(
      'went',
      'iść',
      lemma: 'go',
      sentence: quote,
      studySentence: quote,
    );
    await tester.pumpWidget(
      StudyScope(
        study: study,
        child: MaterialApp(
          theme: buildAppTheme(),
          home: QuizScreen(
            words: [went, word('river', 'rzeka')],
            saveReview: (_) async {},
          ),
        ),
      ),
    );
    if (find.text('rzeka').evaluate().isNotEmpty) {
      await tester.tap(find.text('river'));
      await tester.pump();
      await tester.tap(find.text('Next'));
      await tester.pumpAndSettle();
    }
    expect(find.text('They iść home.', findRichText: true), findsOneWidget);
    await tester.tap(find.text('went'));
    await tester.pump();
    expect(find.text(quote, findRichText: true), findsOneWidget);
    expect(find.text('Correct'), findsOneWidget);
  });

  testWidgets('a wrong answer names the right option for screen readers', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    final words = {'river': 'rzeka', 'field': 'pole'};
    await tester.pumpWidget(
      StudyScope(
        study: study,
        child: MaterialApp(
          theme: buildAppTheme(),
          home: QuizScreen(
            words: [for (final w in words.entries) word(w.key, w.value)],
            saveReview: (_) async {},
          ),
        ),
      ),
    );
    final asksRiver = find.text('rzeka').evaluate().isNotEmpty;
    final (right, wrong) = asksRiver ? ('river', 'field') : ('field', 'river');
    await tester.tap(find.text(wrong));
    await tester.pump();
    expect(
      find.bySemanticsLabel(RegExp('Correct answer\\s+$right')),
      findsOneWidget,
    );
    expect(
      find.bySemanticsLabel(RegExp('Your answer\\s+$wrong')),
      findsOneWidget,
    );
    expect(find.text('Answer: $right'), findsOneWidget);
    semantics.dispose();
  });

  for (final (size, eink) in [
    (const Size(320, 480), false),
    (const Size(360, 480), true),
    (const Size(1000, 700), false),
  ]) {
    testWidgets('the question shows its sentence at $size, e-ink $eink', (
      tester,
    ) async {
      study = Study(StudyAccount.inMemory());
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      Future<void> open(CapturedWord card) => tester.pumpWidget(
        StudyScope(
          study: study,
          child: MaterialApp(
            theme: buildAppTheme(eink: eink),
            home: QuizScreen(key: UniqueKey(), words: [card]),
          ),
        ),
      );

      const quote = 'The old queen ruled the country for forty years.';
      const asked = 'The old królowa ruled the country for forty years.';
      final queen = word(
        'queen',
        'królowa',
        sentence: quote,
        studySentence: quote,
      );
      await open(queen);
      expect(find.text('queen'), findsNothing);
      expect(find.text(asked, findRichText: true), findsOneWidget);
      expect(find.text('Which word fits here?'), findsOneWidget);
      expect(find.text('Example, not from the book'), findsNothing);

      await open(
        word('queen', 'królowa', sentence: 'queen 14', studySentence: quote),
      );
      expect(find.text('Example, not from the book'), findsOneWidget);

      await open(word('queen', 'hetman', sentence: quote));
      expect(find.text('hetman'), findsOneWidget);
      expect(find.text('Choose the word'), findsOneWidget);
      await study.preferences.setQuizInContext(false);
      await open(queen);
      expect(find.text('królowa'), findsOneWidget);
      expect(find.text(asked, findRichText: true), findsNothing);
      expect(find.text('Choose the word'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
