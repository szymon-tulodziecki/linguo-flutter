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

  Future<int> _syncProgress(StudyOutbox box) async {
    var refused = 0;
    for (final progress in box.progress) {
      try {
        await _syncBookmark(progress);
      } catch (error) {
        if (!refusedForGood(error)) rethrow;
        refused++;
      }
      await box.removeProgress(progress);
    }
    return refused;
  }

  Future<void> _syncBookmark(ReadingProgress progress) async {
    final account = _progress[progress.bookKey];
    final saved = account?.openedAt;
    final opened = progress.openedAt;
    if (account != null &&
        saved != null &&
        opened != null &&
        saved.isAfter(opened)) {
      return _upsertProgress(account.alsoReadOn(progress.readDays));
    }
    await _upsertProgress(progress);
    _progress[progress.bookKey] = progress;
  }

  Future<void> _removeUndone(List<CapturedWord> words) =>
      edit((store, settings) async {
        for (final word in words) {
          await undoCapture(store, settings, word);
        }
      });
}
