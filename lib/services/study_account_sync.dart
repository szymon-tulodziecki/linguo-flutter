part of 'study_account.dart';

extension _OutboxSync on StudyAccount {
  Future<void> _syncWords(StudyOutbox box) async {
    final words = box.words;
    if (words.isEmpty) return;
    var refused = 0;
    try {
      await _addAll(words);
    } catch (error) {
      if (!refusedForGood(error)) rethrow;
      refused = await _addOneByOne(words);
    }
    final undone = words.where((word) => !box.holds(word)).toList();
    await box.removeWords(words);
    _refusals = (
      words: _refusals.words + refused,
      positions: _refusals.positions,
    );
    if (undone.isNotEmpty) await _removeUndone(undone);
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
      try {
        await _syncBookmark(progress);
      } catch (error) {
        if (!refusedForGood(error)) rethrow;
        _refusals = (
          words: _refusals.words,
          positions: _refusals.positions + 1,
        );
      }
      await box.removeProgress(progress);
    }
  }

  Future<void> _syncBookmark(ReadingProgress progress) async {
    final stored = _progress[progress.bookKey];
    final saved = stored?.openedAt;
    final opened = progress.openedAt;
    if (stored != null &&
        saved != null &&
        opened != null &&
        saved.isAfter(opened)) {
      return _upsertProgress(stored.alsoReadOn(progress.readDays));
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
