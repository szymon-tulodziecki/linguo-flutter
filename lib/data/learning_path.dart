import 'captured_word.dart';
import 'collection_options.dart';
import 'study_rhythm.dart';
import 'word_collection.dart';

typedef SetRef = ({String collection, String set});

class PathSet {
  const PathSet(this.collection, this.set, this.words);

  final WordCollection collection;
  final SetCopy set;
  final List<CapturedWord> words;

  bool get isTranslated => words.any((word) => word.hasTranslation);
}

class LearningPath {
  LearningPath._(this.sets, this.rhythm, String? chosen)
    : book = _bookFrom(sets, chosen);

  factory LearningPath.of(
    List<CapturedWord> words, {
    CollectionOptions Function(String collectionId) optionsFor = _automatic,
    String? chosen,
    StudyRhythm rhythm = const StudyRhythm(),
  }) {
    final collections = WordCollection.group(words)
      ..sort((a, b) => a.words.first.addedAt.compareTo(b.words.first.addedAt));
    return LearningPath._(
      [
        for (final collection in collections)
          for (final set in optionsFor(collection.id).setsFor(collection))
            PathSet(collection, set, collection.select(set.words)),
      ],
      rhythm,
      chosen,
    );
  }

  static CollectionOptions _automatic(String _) => const CollectionOptions();

  final List<PathSet> sets;
  final StudyRhythm rhythm;
  final WordCollection? book;

  late final List<CapturedWord> started = [
    for (final word in _taught)
      if (word.reps > 0 && _sharesLanguages(word)) word,
  ];

  late final List<CapturedWord> fresh = [
    for (final word in _taught)
      if (word.reps == 0 && word.collectionKey == book?.id) word,
  ]..sort((a, b) => a.addedAt.compareTo(b.addedAt));

  late final List<CapturedWord> bookWords = [
    for (final word in _taught)
      if (word.collectionKey == book?.id) word,
  ];

  late final Iterable<CapturedWord> _taught = {
    for (final item in sets)
      for (final word in item.words)
        if (word.hasTranslation) word.identity: word,
  }.values;

  bool get isEmpty => started.isEmpty && fresh.isEmpty;

  List<WordCollection> get books => {
    for (final item in sets)
      if (item.isTranslated) item.collection.id: item.collection,
  }.values.toList();

  bool _sharesLanguages(CapturedWord word) {
    final sample = book?.words.firstOrNull;
    return word.sourceLanguage == sample?.sourceLanguage &&
        word.targetLanguage == sample?.targetLanguage;
  }

  static WordCollection? _bookFrom(List<PathSet> sets, String? chosen) {
    final taught = [
      for (final item in sets)
        if (item.isTranslated) item.collection,
    ];
    return taught.where((book) => book.id == chosen).firstOrNull ??
        taught.firstOrNull;
  }
}
