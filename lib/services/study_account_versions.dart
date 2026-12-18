part of 'study_account.dart';

extension _Versions on StudyAccount {
  void _remember(String identity, String id, int version) {
    _versions[identity] = version;
    _wordIds[identity] = id;
    _versionsById[id] = version;
  }

  void _forget(String identity) {
    _versions.remove(identity);
    final id = _wordIds.remove(identity);
    if (id != null) _versionsById.remove(id);
  }

  bool _isNewProgress(Map<String, dynamic> row) {
    final bookKey = _bookKeys[row['book_id']];
    if (bookKey == null) return true;
    return !mapEquals(
      _progress[bookKey]?.toRow(),
      ReadingProgress.fromRow({...row, 'book_key': bookKey}).toRow(),
    );
  }
}
