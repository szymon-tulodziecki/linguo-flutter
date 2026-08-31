class BookInProgress {
  const BookInProgress({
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
    required this.sentenceBefore,
    required this.word,
    required this.sentenceAfter,
    required this.partOfSpeech,
    required this.translation,
  });

  final String sentenceBefore;
  final String word;
  final String sentenceAfter;
  final String partOfSpeech;
  final String translation;
}

class VocabularyLedger {
  const VocabularyLedger({
    required this.due,
    required this.learning,
    required this.known,
  });

  final int due;
  final int learning;
  final int known;

  int get total => due + learning + known;
}

const currentBook = BookInProgress(
  title: 'The Old Man and the Sea',
  author: 'Ernest Hemingway',
  percentRead: 38,
);

const lastCapture = CapturedWord(
  sentenceBefore: 'He was an old man who fished alone in a ',
  word: 'skiff',
  sentenceAfter: ' in the Gulf Stream.',
  partOfSpeech: 'rzecz.',
  translation: 'łódka, mała łódź wiosłowa',
);

const ledger = VocabularyLedger(due: 12, learning: 47, known: 8);
