import 'captured_word.dart';
import 'collection_options.dart';
import 'word_collection.dart';

class StudyReminder {
  const StudyReminder({
    required this.collectionId,
    required this.setId,
    required this.setTitle,
    required this.book,
    required this.dueWords,
  });

  final String collectionId;
  final String setId;
  final String setTitle;
  final String book;
  final int dueWords;

  String get payload => '$collectionId\n$setId';

  static (String, String)? target(String? payload) {
    final parts = payload?.split('\n');
    return parts == null ||
            parts.length != 2 ||
            parts.any((part) => part.isEmpty)
        ? null
        : (parts[0], parts[1]);
  }

  static ({String title, List<CapturedWord> words})? setOf(
    (String, String) target,
    List<CapturedWord> words,
    CollectionOptions Function(String collectionId) optionsFor,
  ) {
    final (collectionId, setId) = target;
    final collection = WordCollection.find(words, collectionId);
    if (collection == null) return null;
    for (final set in optionsFor(collection.id).setsFor(collection)) {
      if (set.id == setId) {
        return (title: set.title, words: collection.select(set.words));
      }
    }
    return null;
  }

  static StudyReminder? at(
    DateTime time,
    List<CapturedWord> words,
    CollectionOptions Function(String collectionId) optionsFor,
  ) {
    StudyReminder? best;
    for (final collection in WordCollection.group(words)) {
      for (final set in optionsFor(collection.id).setsFor(collection)) {
        final due = collection
            .select(set.words)
            .where((word) => word.hasTranslation && !word.due.isAfter(time))
            .length;
        if (due > (best?.dueWords ?? 0)) {
          best = StudyReminder(
            collectionId: collection.id,
            setId: set.id,
            setTitle: set.title,
            book: collection.title,
            dueWords: due,
          );
        }
      }
    }
    return best;
  }
}
