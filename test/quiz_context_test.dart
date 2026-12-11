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
        'iść',
        'biec',
        'widzieć',
        'jeść',
      });
    }
    expect(
      quizOptions(words[5], words, Random(1)),
      containsAll(['królowa', 'rzeka']),
    );
  });

  test('forms of one word are offered when nothing else is left', () {
    final went = word('went', 'iść', lemma: 'go');
    final goes = word('goes', 'chodzić', lemma: 'go');
    expect(quizOptions(went, [went, goes], Random(1)).toSet(), {
      'iść',
      'chodzić',
    });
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
      const gap = 'The old _____ ruled the country for forty years.';
      await open(
        word('queen', 'królowa', sentence: quote, studySentence: quote),
      );
      expect(find.text('queen'), findsOneWidget);
      expect(find.text(gap, findRichText: true), findsOneWidget);
      expect(find.text('What does it mean here?'), findsOneWidget);
      expect(find.text('Example, not from the book'), findsNothing);

      await open(
        word('queen', 'królowa', sentence: 'queen 14', studySentence: quote),
      );
      expect(find.text('Example, not from the book'), findsOneWidget);

      await open(word('queen', 'hetman', sentence: quote));
      expect(find.text(gap, findRichText: true), findsNothing);
      expect(find.text('Choose the translation'), findsOneWidget);
      await study.preferences.setQuizInContext(false);
      await open(
        word('queen', 'królowa', sentence: quote, studySentence: quote),
      );
      expect(find.text('queen'), findsOneWidget);
      expect(find.text(gap, findRichText: true), findsNothing);
      expect(find.text('Choose the translation'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
