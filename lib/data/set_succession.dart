import 'collection_options.dart';
import 'word_collection.dart';

extension SetSuccession on CollectionOptions {
  SetCopy? setAfter(WordCollection collection, String setId) {
    final sets = setsFor(collection);
    final place = sets.indexWhere((set) => set.id == setId);
    return [...sets.skip(place + 1), ...sets.take(place)]
        .where(
          (set) =>
              !set.learned &&
              collection.select(set.words).any((word) => word.hasTranslation),
        )
        .firstOrNull;
  }

  SetCopy? setContinuing(
    CollectionOptions before,
    String setId,
    WordCollection collection,
  ) {
    final old = before
        .setsFor(collection)
        .where((set) => set.id == setId)
        .firstOrNull;
    if (old == null) return null;
    final members = collection.select(old.words);
    final word =
        members.where((word) => word.reps == 0).firstOrNull ??
        members.firstOrNull;
    final sets = setsFor(collection);
    return sets
        .where(
          (set) =>
              set.id == setId && !set.fills ||
              word != null && set.words.contains(word.identity),
        )
        .firstOrNull;
  }
}
