import 'package:flutter/foundation.dart';

import '../data/captured_word.dart';
import '../data/collection_options.dart';
import '../data/review_mode.dart';
import '../data/study_plan.dart';
import '../data/word_collection.dart';
import 'study_account.dart';
import 'study_preferences.dart';

import '../utils/day.dart';
import 'translated_study_set.dart';
import 'translation_service.dart';

class WordService {
  WordService(this.account);

  final StudyAccount account;
  final revision = ValueNotifier<int>(0);

  Future<List<CapturedWord>> load() async => account.words;

  Future<T> edit<T>(StudyEdit<T> operation, {ReviewMode? reviewMode}) async {
    try {
      return await account.edit(operation, reviewMode: reviewMode);
    } finally {
      revision.value++;
    }
  }

  Future<bool> add(CapturedWord word) => edit((store, _) => store.add(word));
  Future<void> saveReview(CapturedWord reviewed, ReviewMode mode) =>
      edit((store, _) => store.saveReview(reviewed), reviewMode: mode);
  Future<void> savePractice(
    CapturedWord word,
    ReviewMode mode, {
    bool? correct,
  }) async {
    await account.savePractice(
      word,
      mode,
      at: DateTime.now(),
      correct: correct,
    );
    revision.value++;
  }

  Future<void> translateSet(
    WordCollection collection,
    SetCopy set,
    String target, {
    required bool duplicate,
  }) async {
    try {
      await translateStudySet(
        account,
        collection,
        set,
        target,
        duplicate: duplicate,
        translate: TranslationService.translate,
      );
    } finally {
      revision.value++;
    }
  }

  Future<void> setTranslation(CapturedWord word, String translation) =>
      edit((store, _) => store.update(word, translation: translation));

  Future<void> saveSuggestion(CapturedWord suggested) =>
      edit((store, _) => store.applySuggestion(suggested));

  Future<void> trash(CapturedWord word) =>
      edit((store, _) => store.trash(word, DateTime.now()));

  Future<void> restore(CapturedWord word) =>
      edit((store, _) => store.restore(word));

  Future<void> undoCapture(CapturedWord word) {
    final practised = account.words.any(
      (saved) => saved.identity == word.identity && saved.reps > 0,
    );
    return practised ? trash(word) : remove(word);
  }

  Future<void> remove(CapturedWord word) => edit((store, preferences) async {
    final collection = WordCollection.find(
      await store.load(),
      word.collectionKey,
    );
    if (collection != null) {
      await preferences.removeWord(collection, word.identity);
    }
    await store.remove(word);
  });

  Future<void> addToSet(
    WordCollection collection,
    String setId,
    CapturedWord word, {
    required bool mustBeNew,
  }) => edit((store, preferences) async {
    await store.addToSet(word, mustBeNew: mustBeNew);
    await preferences.addSetWord(collection, setId, word.identity);
  });

  Future<void> removeCollection(String id) => edit((store, preferences) async {
    await store.removeCollection(id);
    await preferences.forgetCollection(id);
  });

  Future<Set<String>> savedKeys() async =>
      (await load()).map((w) => w.key).toSet();
  Future<List<CapturedWord>> today() async {
    final now = DateTime.now();
    return StudyPlan.wordsFor(
      dayOf(now),
      account.preferences.path(await load()),
      now: now,
    );
  }
}
