import 'package:flutter_test/flutter_test.dart';
import 'package:linguo/data/captured_word.dart';
import 'package:linguo/data/word_collection.dart';
import 'package:linguo/services/review_scheduler.dart';
import 'package:linguo/services/study_preferences.dart';
import 'package:linguo/services/translation_service.dart';
import 'package:linguo/services/word_store.dart';

CapturedWord word(int index, {String? translation}) => CapturedWord(
  word: 'word$index',
  sentence: '',
  translation: translation,
  bookId: 'book',
  addedAt: DateTime(2026).add(Duration(seconds: index)),
  due: DateTime(2026),
);

WordCollection collectionOf(Iterable<CapturedWord> words) =>
    WordCollection.group(words.toList()).single;

void main() {
  test('a renamed set never receives new captures', () async {
    final preferences = StudyPreferences();
    addTearDown(preferences.dispose);
    final first = collectionOf(List.generate(28, word));
    await preferences.renameSet(first, 'batch-2', 'Verbs');
    final grown = collectionOf(List.generate(40, word));
    final sets = preferences.collection(grown.id).setsFor(grown);
    expect(sets.map((set) => (set.title, set.words.length)), [
      ('Set 1', 20),
      ('Verbs', 8),
      ('Set 3', 12),
    ]);
  });

  test('automatic sets regroup on every resize beside a renamed set', () async {
    final preferences = StudyPreferences();
    addTearDown(preferences.dispose);
    final collection = collectionOf(List.generate(45, word));
    await preferences.renameSet(collection, 'batch-2', 'Kept');
    await preferences.setWordsPerSet(10, collection.words);
    await preferences.setWordsPerSet(5, collection.words);
    final sets = preferences.collection(collection.id).setsFor(collection);
    expect(
      sets.where((set) => set.title != 'Kept').map((set) => set.words.length),
      [5, 5, 5, 5, 5],
    );
    expect(sets.singleWhere((set) => set.title == 'Kept').words, hasLength(20));
  });

  test('a larger size merges untouched automatic sets', () async {
    final preferences = StudyPreferences();
    addTearDown(preferences.dispose);
    final collection = collectionOf(List.generate(25, word));
    List<int> lengths() => preferences
        .collection(collection.id)
        .setsFor(collection)
        .map((set) => set.words.length)
        .toList();
    expect(lengths(), [20, 5]);
    await preferences.setWordsPerSet(50, collection.words);
    expect(lengths(), [25]);
  });

  test('a recaptured word returns to automatic sets after an undo', () async {
    final preferences = StudyPreferences();
    addTearDown(preferences.dispose);
    final collection = collectionOf(List.generate(3, word));
    final removed = word(1).identity;
    await preferences.removeSetWord(collection, 'batch-1', removed);
    await preferences.restoreSetWord(collection, 'batch-1', removed, 1);
    expect(preferences.collection(collection.id).detached, isEmpty);
  });

  test('a review keeps a translation edited on another device', () async {
    final store = WordStore([word(0, translation: 'nowe')]);
    final stale = word(0, translation: 'stare');
    await store.saveReview(ReviewScheduler.grade(stale, true));
    final saved = (await store.load()).single;
    expect(saved.translation, 'nowe');
    expect(saved.reps, 1);
  });

  test('a provider result with only punctuation is a missing translation', () {
    expect(
      () => TranslationService.parseResponse({
        'responseStatus': 200,
        'responseData': {'translatedText': '...'},
      }),
      throwsA(isA<MissingTranslation>()),
    );
  });
}
