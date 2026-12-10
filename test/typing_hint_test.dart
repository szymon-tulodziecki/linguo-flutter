import 'package:flutter_test/flutter_test.dart';
import 'package:linguo/data/captured_word.dart';
import 'package:linguo/data/typing_hint.dart';
import 'package:linguo/services/typing_session.dart';

CapturedWord word(
  String spelling,
  String translation,
  String? sentence, {
  String? lemma,
  String? translated,
  String target = 'pl',
}) => CapturedWord(
  word: spelling,
  translation: translation,
  lemma: lemma,
  sentence: sentence ?? '',
  studySentence: sentence,
  sentenceTranslation: translated,
  targetLanguage: target,
  addedAt: DateTime(2026),
  due: DateTime(2026),
);

void main() {
  test('the word is replaced by its form in the translated sentence', () {
    final went = word(
      'went',
      'iść',
      'They went home.',
      lemma: 'go',
      translated: 'Oni *poszli* do domu.',
    );
    expect(typingSentence(went), 'They *poszli* home.');
    expect(
      typingSentence(
        word(
          'queen',
          'królowa',
          'The queen ruled.',
          translated: '*Królowa* rządziła.',
        ),
      ),
      'The *królowa* ruled.',
    );
    expect(
      typingSentence(word('apple', 'jabłko', 'An apple is green.')),
      'An *jabłko* is green.',
    );
    expect(
      typingSentence(
        word(
          'rises',
          'aufstehen',
          'He rises early.',
          translated: 'Er *steht* früh *auf*.',
          target: 'de',
        ),
      ),
      'He *aufstehen* early.',
    );
  });

  test('the answer never stays visible', () {
    expect(
      typingSentence(
        word('queen', 'królowa', "The queen loved the queen's garden."),
      ),
      "The *królowa* loved the *królowa*'s garden.",
    );
    expect(
      typingSentence(word('cat', 'kot', 'The cat chased other cats.')),
      isNull,
    );
    expect(
      typingSentence(word('cats', 'kot', 'The cats saw a cat.', lemma: 'cat')),
      'The *kot* saw a *kot*.',
    );
    expect(typingSentence(word('cat', 'kot', 'No such animal.')), isNull);
    expect(typingSentence(word('cat', 'kot', null)), isNull);
    expect(typingSentence(word('猫', 'kot', '私は猫が好きです。')), '私は*kot*が好きです。');
  });

  test('the dictionary form counts only without a sentence', () async {
    for (final accepted in [true, false]) {
      final session = TypingSession(
        [word('went', 'iść', null, lemma: 'go')],
        save: (_) async {},
        acceptsLemma: (_) => accepted,
      );
      await session.submit('Go');
      expect(session.correct, accepted);
    }
  });
}
