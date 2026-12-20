part of 'study_account.dart';

extension _OutboxSync on StudyAccount {
  Future<int> _syncWords(StudyOutbox box) async {
    final words = box.words;
    if (words.isEmpty) return 0;
    var refused = 0;
    try {
      await _addAll(words);
    } catch (error) {
      if (!refusedForGood(error)) rethrow;
      refused = await _addOneByOne(words);
    }
    final undone = words.where((word) => !box.holds(word)).toList();
    await box.removeWords(words);
    if (undone.isNotEmpty) await _removeUndone(undone);
    return refused;
  }

  Future<int> _addOneByOne(List<CapturedWord> words) async {
    var refused = 0;
    for (final word in words) {
      try {
        await _addAll([word]);
      } catch (error) {
        if (!refusedForGood(error)) rethrow;
        refused++;
      }
    }
    return refused;
  }

  Future<void> _syncProgress(StudyOutbox box) async {
    for (final progress in box.progress) {
      final saved = _progress[progress.bookKey]?.openedAt;
      final opened = progress.openedAt;
      if (saved == null || opened == null || !saved.isAfter(opened)) {
        await _upsertProgress(progress);
        _progress[progress.bookKey] = progress;
      } else {
        await _upsertProgress(
          _progress[progress.bookKey]!.alsoReadOn(progress.readDays),
        );
      }
      await box.removeProgress(progress);
    }
  }

  Future<void> _removeUndone(List<CapturedWord> words) =>
      edit((store, settings) async {
        for (final word in words) {
          final collection = WordCollection.find(
            await store.load(),
            word.collectionKey,
          );
          if (collection != null) {
            await settings.removeWord(collection, word.identity);
          }
          await store.remove(word);
        }
      });
}
