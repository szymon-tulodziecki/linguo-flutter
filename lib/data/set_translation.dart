import 'captured_word.dart';
import 'collection_options.dart';
import 'word_collection.dart';

class PlannedTranslation {
  const PlannedTranslation(this.word, {required this.reused});

  final CapturedWord word;
  final bool reused;
}

List<PlannedTranslation> planSetTranslation(
  List<CapturedWord> saved,
  SetCopy set,
  String target,
  DateTime at,
) {
  final byIdentity = {for (final word in saved) word.identity: word};
  final members = set.words
      .map((identity) => byIdentity[identity])
      .whereType<CapturedWord>()
      .toList();
  if (members.isEmpty) throw StateError('The set has no words to translate.');
  return [
    for (final word in members.map((member) => member.inLanguage(target, at)))
      if (byIdentity[word.identity] case final existing?
          when existing.hasTranslation)
        PlannedTranslation(existing, reused: true)
      else
        PlannedTranslation(word, reused: false),
  ];
}

SetCopy translatedSetCopy(
  SetCopy set,
  List<CapturedWord> translated, {
  required bool duplicate,
}) => SetCopy(
  id: newSetId(),
  title: duplicate ? copyTitle(set.title) : set.title,
  words: [for (final word in translated) word.identity],
);

Map<String, CollectionOptions> optionsWithTranslatedSet(
  CollectionOptions Function(String collectionId) optionsFor, {
  required WordCollection source,
  required String sourceSetId,
  required WordCollection destination,
  required SetCopy translated,
  required bool duplicate,
}) {
  final updated = {
    destination.id: optionsFor(destination.id)
        .withAddedSet(destination, translated),
  };
  if (!duplicate) {
    updated[source.id] = (updated[source.id] ?? optionsFor(source.id))
        .withoutSet(source, sourceSetId);
  }
  return updated;
}
