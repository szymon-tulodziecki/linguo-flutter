import 'captured_word.dart';
import 'collection_options.dart';
import 'word_collection.dart';

typedef SetRef = ({String collection, String set});

enum SetStage { untranslated, waiting, current, learned }

class PathSet {
  const PathSet(this.collection, this.set, this.words);

  static const recallGoal = 3;

  final WordCollection collection;
  final SetCopy set;
  final List<CapturedWord> words;

  SetRef get ref => (collection: collection.id, set: set.id);
  int get practised => words.where((word) => word.reps > 0).length;
  int get missed => words.where((word) => word.toRelearn).length;
  bool get known =>
      words.isNotEmpty && words.every((word) => word.state == WordState.known);
  bool get isTranslated => words.any((word) => word.hasTranslation);
  bool get canBeLearned => !set.learned && isTranslated;
  bool get canBeMarkedLearned =>
      canBeLearned &&
      words.every(
        (word) => !word.hasTranslation || word.recallDays.length >= recallGoal,
      );
}

class LearningPath {
  LearningPath._(this.words, this.sets, SetRef? chosen) {
    final learning = _queueFrom(
      sets.where((item) => item.ref == chosen).firstOrNull,
    ).firstOrNull;
    current = learning;
    next = learning == null
        ? null
        : _queueFrom(learning).where((item) => item != learning).firstOrNull;
  }

  factory LearningPath.of(
    List<CapturedWord> words, {
    CollectionOptions Function(String collectionId) optionsFor = _automatic,
    SetRef? chosen,
  }) {
    final collections = WordCollection.group(words)
      ..sort((a, b) => a.words.first.addedAt.compareTo(b.words.first.addedAt));
    return LearningPath._(words, [
      for (final collection in collections)
        for (final set in optionsFor(collection.id).setsFor(collection))
          PathSet(collection, set, collection.select(set.words)),
    ], chosen);
  }

  static const carriedLimit = 10;

  static CollectionOptions _automatic(String _) => const CollectionOptions();

  final List<CapturedWord> words;
  final List<PathSet> sets;
  late final PathSet? current;
  late final PathSet? next;

  late final List<CapturedWord> planned = [
    ...?current?.words.where((word) => word.hasTranslation),
  ];

  late final List<CapturedWord> toRelearn = _toRelearn();

  late final Set<String> _own = {
    for (final word in current?.words ?? const <CapturedWord>[]) word.identity,
  };

  List<CapturedWord> get carried => toRelearn.take(carriedLimit).toList();

  List<CapturedWord> get practice => [...carried, ...?current?.words];

  bool get canPractise => practice.any((word) => word.hasTranslation);

  bool isOwn(CapturedWord word) => _own.contains(word.identity);

  SetStage stageOf(PathSet item) {
    if (item.ref == current?.ref) return SetStage.current;
    if (item.set.learned) return SetStage.learned;
    return item.canBeLearned ? SetStage.waiting : SetStage.untranslated;
  }

  PathSet? find(SetRef ref) =>
      sets.where((item) => item.ref == ref).firstOrNull;

  Iterable<PathSet> _queueFrom(PathSet? first) {
    if (first == null) return sets.where((item) => item.canBeLearned);
    final own = sets.where((s) => s.collection.id == first.collection.id);
    return [
      ...own.skipWhile((item) => item.ref != first.ref),
      ...own.takeWhile((item) => item.ref != first.ref),
      ...sets.where((s) => s.collection.id != first.collection.id),
    ].where((item) => item.canBeLearned);
  }

  List<CapturedWord> _toRelearn() {
    final grouped = {
      for (final item in sets)
        for (final word in item.words) word.identity: word,
    };
    final missed =
        grouped.values
            .where(
              (word) => word.toRelearn && word.hasTranslation && !isOwn(word),
            )
            .toList()
          ..sort((a, b) => a.due.compareTo(b.due));
    final pair = current?.words.firstOrNull ?? missed.firstOrNull;
    return missed
        .where(
          (word) =>
              word.sourceLanguage == pair?.sourceLanguage &&
              word.targetLanguage == pair?.targetLanguage,
        )
        .toList();
  }
}
