import 'package:flutter_test/flutter_test.dart';
import 'package:linguo/data/answer_alphabet.dart';
import 'package:linguo/data/captured_word.dart';
import 'package:linguo/data/quiz_question.dart';
import 'package:linguo/data/study_mode.dart';

CapturedWord word(
  String spelling, {
  String translation = 'x',
  String target = 'pl',
  String source = 'en',
}) => CapturedWord(
  word: spelling,
  translation: translation,
  sentence: '',
  sourceLanguage: source,
  targetLanguage: target,
  addedAt: DateTime(2026),
  due: DateTime(2026),
);

void main() {
  for (final (spelling, target, typed) in [
    ('ship', 'pl', true),
    ('café', 'pl', true),
    ("don't", 'pl', true),
    ('donʼt', 'pl', true),
    ('well-known', 'pl', true),
    ('жизнь', 'pl', false),
    ('λόγος', 'pl', false),
    ('船', 'pl', false),
    ('中国', 'pl', false),
    ('コーヒー', 'pl', false),
    ('ひらがな', 'pl', false),
    ('한국', 'pl', false),
    ('كتاب', 'pl', false),
    ('ship', 'uk', true),
    ('жизнь', 'uk', true),
    ('船', 'uk', false),
    ('ship', 'ja', true),
    ('コーヒー', 'ja', true),
    ('жизнь', 'ja', false),
  ]) {
    test('$spelling typed by a reader of $target: $typed', () {
      expect(canBeTyped(word(spelling, target: target)), typed);
    });
  }

  final ship = word('ship', translation: 'statek');
  final sea = word('sea', translation: 'morze');
  final life = word('жизнь', translation: 'życie');
  final world = word('мир', translation: 'świat');

  test('the plan never asks to type words in another alphabet', () {
    expect(StudyMode.forPlan([ship, sea], [ship, sea]), StudyMode.quiz);
    expect(StudyMode.forPlan([ship], [ship, sea]), StudyMode.typing);
    expect(StudyMode.forPlan([life, world], [life, world]), StudyMode.quiz);
    expect(StudyMode.forPlan([life], [life, world]), StudyMode.quiz);
    expect(StudyMode.forPlan([life], [life]), StudyMode.flashcards);
  });

  test('other words fill a quiz only when typing is not possible', () {
    expect(extraQuizChoices([ship], [ship, sea]), isEmpty);
    expect(extraQuizChoices([life, world], [life, world, sea]), isEmpty);
    expect(extraQuizChoices([life], [life, world]), [life, world]);
    final japanese = word('船', translation: 'statek', source: 'ja');
    expect(quizFits([life], others: [life, japanese]), isFalse);
  });

  test('a mode says why it is not available', () {
    expect(
      StudyMode.typing.whyUnavailable([life], [life]),
      'Needs another keyboard',
    );
    expect(StudyMode.typing.whyUnavailable([life, ship], [life, ship]), isNull);
    expect(
      StudyMode.quiz.whyUnavailable([ship], [ship, sea]),
      'Needs two different translations',
    );
    expect(StudyMode.flashcards.whyUnavailable([life], [life]), isNull);
  });
}
