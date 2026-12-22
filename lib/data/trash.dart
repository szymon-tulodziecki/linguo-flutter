import '../utils/day.dart';
import '../utils/plural.dart';
import 'captured_word.dart';
import 'set_copy.dart';
import 'word_collection.dart';

const trashDays = 7;

sealed class TrashItem {
  const TrashItem(this.collection, this.removedAt);

  final WordCollection collection;
  final DateTime removedAt;

  String get title;
  String get kind;

  int daysLeft(DateTime now) =>
      dayNumber(removedAt) + trashDays - dayNumber(now);

  String detail(DateTime now) {
    final left = daysLeft(now);
    return '$kind · ${left < 1 ? 'last day' : '${counted(left, 'day')} left'}'
        ' · ${collection.title}';
  }
}

class TrashedSet extends TrashItem {
  TrashedSet(WordCollection collection, this.set)
    : super(collection, set.removedAt!);

  final SetCopy set;

  @override
  String get title => set.title;
  @override
  String get kind =>
      'Set of ${counted(collection.select(set.words).length, 'word')}';
}

class TrashedWord extends TrashItem {
  TrashedWord(WordCollection collection, this.word)
    : super(collection, word.removedAt!);

  final CapturedWord word;

  @override
  String get title => word.word;
  @override
  String get kind => 'Word';
}

List<TrashItem> trashOf({
  required List<CapturedWord> words,
  required List<CapturedWord> removedWords,
  required Iterable<({String collection, SetCopy set})> removedSets,
  required DateTime now,
}) {
  final titles = {
    for (final collection in WordCollection.group([...words, ...removedWords]))
      collection.id: collection.title,
  };
  final kept = {
    for (final collection in WordCollection.group(words))
      collection.id: collection,
  };
  WordCollection collection(String id) =>
      kept[id] ??
      WordCollection(id: id, title: titles[id] ?? 'Collected words', words: []);
  final expired = now.subtract(const Duration(days: trashDays));
  return [
      for (final (collection: id, :set) in removedSets)
        if (titles.containsKey(id)) TrashedSet(collection(id), set),
      for (final word in removedWords)
        TrashedWord(collection(word.collectionKey), word),
    ].where((item) => item.removedAt.isAfter(expired)).toList()
    ..sort((a, b) => b.removedAt.compareTo(a.removedAt));
}
