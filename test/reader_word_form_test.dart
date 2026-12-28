import 'package:flutter_test/flutter_test.dart';
import 'package:linguo/data/captured_word.dart';
import 'package:linguo/data/reader_translation.dart';
import 'package:linguo/data/vocabulary.dart';

final at = DateTime(2026, 12, 28);

CapturedWord word(
  String text,
  String sentence, {
  String? translation,
  String? marked,
  String? studySentence,
  String source = 'en',
  String target = 'pl',
  String? partOfSpeech,
  String? place,
  TranslationSource translationSource = TranslationSource.context,
}) => CapturedWord(
  word: text,
  sentence: sentence,
  studySentence: studySentence ?? sentence,
  sentenceTranslation: marked,
  translation: translation,
  translationSource: translationSource,
  sourceLanguage: source,
  targetLanguage: target,
  partOfSpeech: partOfSpeech,
  readerOccurrence: place,
  addedAt: at,
  due: at,
);

void main() {
  test('takes the form used in the translated sentence', () {
    final went = word(
      'went',
      'They went home.',
      translation: 'iść',
      marked: 'Oni *poszli* do domu.',
    );
    expect(readerTranslation(went, 'went'), 'poszli');
  });

  test('ignores the form of a sentence that is not from the book', () {
    final spoon = word(
      'spoon',
      'spoon 12 the',
      translation: 'łyżka',
      studySentence: 'She eats with a spoon.',
      marked: 'Ona je *łyżką*.',
    );
    expect(readerTranslation(spoon, 'spoon'), 'łyżka');
  });

  test('follows the capital letter of the captured occurrence', () {
    final dogs = word('dogs', 'Dogs chase dogs.', translation: 'psy');
    expect(readerTranslation(dogs, 'Dogs'), 'Psy');
    expect(readerTranslation(dogs, 'dogs'), 'psy');
    expect(readerTranslation(word('dogs', 'Dogs bark.'), 'Dogs'), isNull);
    final london = word(
      'london',
      'I love London.',
      translation: 'londyn',
      marked: '*Londyn* kocham.',
    );
    expect(readerTranslation(london, 'London'), 'Londyn');
  });

  test('knows that German nouns are always capitalised', () {
    final haus = word(
      'haus',
      'Das Haus ist alt.',
      translation: 'dom',
      source: 'de',
    );
    expect(readerTranslation(haus, 'Haus'), 'dom');
    final house = word(
      'house',
      'The house is old.',
      translation: 'haus',
      target: 'de',
      partOfSpeech: 'noun',
    );
    expect(readerTranslation(house, 'house'), 'Haus');
  });

  group('a trashed word captured in another sentence', () {
    final again = word('bank', 'She works at a bank.', place: '0:90');
    CapturedWord recaptured(TranslationSource source) {
      final trashed = word(
        'bank',
        'They sat on the bank.',
        translation: 'brzeg',
        marked: 'Siedzieli na *brzegu*.',
        place: '0:17',
        translationSource: source,
      ).copyWith(reps: 3, removedAt: () => at);
      final (restored, added) = Vocabulary([trashed]).withAdded(again);
      expect(added, isTrue);
      return restored.kept.single;
    }

    test('takes the new sentence and waits for its translation', () {
      final restored = recaptured(TranslationSource.context);
      expect(restored.sentence, again.sentence);
      expect(restored.readerOccurrence, '0:90');
      expect(restored.sentenceTranslation, isNull);
      expect(restored.awaitsContext, isTrue);
      expect(restored.reps, 3);
    });

    test('keeps a translation edited by hand', () {
      final restored = recaptured(TranslationSource.manual);
      expect(restored.translation, 'brzeg');
      expect(restored.awaitsContext, isFalse);
    });
  });
}
