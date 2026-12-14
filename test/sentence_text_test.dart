import 'package:flutter_test/flutter_test.dart';
import 'package:linguo/utils/sentence_text.dart';

String around(String text, String word) {
  final start = text.indexOf(word);
  return sentenceAround(text, start, start + word.length);
}

void main() {
  test('a sentence ends at its own mark and at a line break', () {
    const text = 'Chapter one\n\nShe ran. He sat down! Was it late?\n\nNext.';
    expect(around(text, 'ran'), 'She ran.');
    expect(around(text, 'sat'), 'He sat down!');
    expect(around(text, 'late'), 'Was it late?');
    expect(around(text, 'Chapter'), 'Chapter one');
    expect(around(text, 'Next'), 'Next.');
  });

  test('titles, initials and addresses do not end a sentence', () {
    const text =
        'The plate bore the name W. Rabbit. Mr. Smith read it online at '
        'www.gutenberg.org today. It was I. She left.';
    expect(around(text, 'plate'), 'The plate bore the name W. Rabbit.');
    expect(
      around(text, 'online'),
      'Mr. Smith read it online at www.gutenberg.org today.',
    );
    expect(around(text, 'left'), 'She left.');
  });

  test('abbreviations of every supported language stay inside', () {
    for (final sentence in [
      'He visited several cities, e.g. London and Paris.',
      'The ship of Capt. Nemo sailed north.',
      'They chose No. 5 for luck.',
      'Spotkał go prof. Nowak na ulicy.',
      'Mieszkał przy ul. Długiej w Warszawie.',
      'Er mag große Städte, z. B. Berlin und Wien.',
      'La Sra. García vive aquí.',
      'Przyszedł o godz. 15 do domu.',
      'Kupił to za ok. 20 złotych.',
      'Uczy w szkole im. Jana Pawła.',
      'Czekał na pl. Wolności wieczorem.',
      'He lives near Mt. Everest today.',
      'On Jan. 5 the ship sailed.',
      'Then Sen. Warren spoke loudly.',
    ]) {
      final text = 'Before it. $sentence After it.';
      final last = sentence.split(' ').last.replaceAll('.', '');
      expect(around(text, last), sentence);
    }
    expect(around('He said no. She left.', 'said'), 'He said no.');
    expect(around('To był zły sen. Wstał.', 'zły'), 'To był zły sen.');
  });

  test('a lone typographic quote is dropped', () {
    const speech = '“You must come along now! We are late.”';
    expect(around(speech, 'along'), 'You must come along now!');
    expect(around(speech, 'late'), 'We are late.');
    expect(around('„Komm mit.“ Er ging.', 'mit'), '„Komm mit.“');
  });

  test('an excerpt keeps whole words around the target', () {
    const long =
        'There was a bright brass plate on the door of the house with a name.';
    final excerpt = excerptAround(long, 'plate', 30);
    expect(excerpt, startsWith('…'));
    expect(excerpt, endsWith('…'));
    expect(excerpt, contains(' plate '));
    expect(excerpt.length, lessThanOrEqualTo(32));
    expect(long, contains(excerpt.replaceAll('…', '')));
    expect(excerptAround('Short one.', 'one', 30), 'Short one.');
  });

  test('Japanese sentences and words are found without spaces', () {
    expect(around('猫がいる。犬もいる。', '犬'), '犬もいる。');
    expect(occurrencesOf('猫', '私は猫が好きです。').single.start, 2);
    expect(occurrencesOf('well', 'A well-known story.'), isEmpty);
  });

  test('speech keeps its quotes and its speaker', () {
    const text = '"What trial is it?" asked Alice. "Well! Come along now."';
    expect(around(text, 'trial'), '"What trial is it?" asked Alice.');
    expect(around(text, 'Well'), 'Well!');
    expect(around(text, 'along'), 'Come along now.');
  });

  test('only whole, readable sentences count as complete', () {
    expect(isCompleteSentence('The old queen ruled them.', 'en'), isTrue);
    expect(isCompleteSentence('"Where is the queen now?"', 'en'), isTrue);
    expect(isCompleteSentence('Łódka płynie po rzece.', 'pl'), isTrue);
    expect(isCompleteSentence('He sat down.', 'en'), isTrue);
    expect(
      isCompleteSentence(
        '${List.filled(longestStudySentence, 'Word').join(' ')}.',
        'en',
      ),
      isTrue,
    );
    expect(isCompleteSentence('„Wo ist die Königin jetzt?“', 'de'), isTrue);
    expect(isCompleteSentence('「女王はどこにいますか？」', 'ja'), isTrue);
    for (final broken in [
      'The ship of Capt.',
      '',
      'letter.',
      'of river and',
      'CHAPTER IV. THE OLD BRIDGE.',
      'and then she went home again.',
      'She went to the',
      '${List.filled(longestStudySentence + 1, 'Word').join(' ')}.',
    ]) {
      expect(isCompleteSentence(broken, 'en'), isFalse, reason: broken);
    }
  });

  test('clipping a long sentence keeps the word', () {
    final long = '${'before ' * 200}target ${'after ' * 200}';
    final clipped = clipAround(long, 'target', 100);
    expect(clipped, hasLength(100));
    expect(clipped, contains('target'));
    expect(clipAround('short', 'short', 100), 'short');
  });
}
