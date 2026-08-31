enum WordState { fresh, learning, known }

class Book {
  const Book({
    required this.title,
    required this.author,
    required this.percentRead,
  });

  final String title;
  final String author;
  final int percentRead;
}

class CapturedWord {
  const CapturedWord({
    required this.word,
    required this.translation,
    required this.partOfSpeech,
    required this.sentenceBefore,
    required this.sentenceAfter,
    required this.state,
    this.dueInDays,
  });

  final String word;
  final String translation;
  final String partOfSpeech;
  final String sentenceBefore;
  final String sentenceAfter;
  final WordState state;
  final int? dueInDays;

  String get sentence => '$sentenceBefore$word$sentenceAfter';
}

const currentBook = Book(
  title: 'The Old Man and the Sea',
  author: 'Ernest Hemingway',
  percentRead: 38,
);

const capturedWords = <CapturedWord>[
  CapturedWord(
    word: 'skiff',
    translation: 'łódka, mała łódź wiosłowa',
    partOfSpeech: 'rzecz.',
    sentenceBefore: 'He was an old man who fished alone in a ',
    sentenceAfter: ' in the Gulf Stream.',
    state: WordState.fresh,
    dueInDays: 0,
  ),
  CapturedWord(
    word: 'gaunt',
    translation: 'wychudzony, wymizerowany',
    partOfSpeech: 'przym.',
    sentenceBefore: 'The old man was thin and ',
    sentenceAfter: ' with deep wrinkles in the back of his neck.',
    state: WordState.learning,
    dueInDays: 0,
  ),
  CapturedWord(
    word: 'furled',
    translation: 'zwinięty (o żaglu)',
    partOfSpeech: 'przym.',
    sentenceBefore: 'The sail was patched and, ',
    sentenceAfter: ', it looked like the flag of permanent defeat.',
    state: WordState.learning,
    dueInDays: 2,
  ),
  CapturedWord(
    word: 'harpoon',
    translation: 'harpun',
    partOfSpeech: 'rzecz.',
    sentenceBefore: 'He kept the ',
    sentenceAfter: ' ready with its line coiled beside him.',
    state: WordState.known,
    dueInDays: 21,
  ),
  CapturedWord(
    word: 'brittle',
    translation: 'kruchy, łamliwy',
    partOfSpeech: 'przym.',
    sentenceBefore: 'The line was old and ',
    sentenceAfter: ' from the salt and the sun.',
    state: WordState.known,
    dueInDays: 34,
  ),
];

List<CapturedWord> get wordsDueToday =>
    capturedWords.where((w) => (w.dueInDays ?? 99) == 0).toList();

const readerParagraphs = <String>[
  'He was an old man who fished alone in a skiff in the Gulf Stream and he '
      'had gone eighty-four days now without taking a fish.',
  'In the first forty days a boy had been with him. But after forty days '
      'without a fish the boy’s parents had told him that the old man was '
      'now definitely and finally salao, which is the worst form of unlucky.',
  'The old man was thin and gaunt with deep wrinkles in the back of his neck. '
      'The brown blotches of the benevolent skin cancer the sun brings from '
      'its reflection on the tropic sea were on his cheeks.',
];
