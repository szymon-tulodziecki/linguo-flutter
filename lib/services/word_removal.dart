import '../data/captured_word.dart';
import '../data/word_collection.dart';
import 'study_preferences.dart';
import 'word_store.dart';

Future<void> trashWord(
  WordStore store,
  StudyPreferences preferences,
  CapturedWord word,
) async {
  final collection = await _collectionOf(store, word);
  if (collection != null) await preferences.storeSets(collection);
  await store.trash(word, DateTime.now());
}

Future<void> deleteWord(
  WordStore store,
  StudyPreferences preferences,
  CapturedWord word,
) async {
  final collection = await _collectionOf(store, word);
  if (collection != null) {
    await preferences.removeWord(collection, word.identity);
  }
  await store.remove(word);
}

Future<void> undoCapture(
  WordStore store,
  StudyPreferences preferences,
  CapturedWord word,
) async => await store.holdsOnlyCapture(word)
    ? deleteWord(store, preferences, word)
    : trashWord(store, preferences, word);

Future<WordCollection?> _collectionOf(
  WordStore store,
  CapturedWord word,
) async => WordCollection.find(await store.load(), word.collectionKey);
