part of 'study_account.dart';

extension _RemoteRows on StudyAccount {
  void _remember(String identity, String id, int version) {
    _wordIds[identity] = id;
    _versions[id] = version;
  }

  void _forget(String identity) {
    final id = _wordIds.remove(identity);
    if (id != null) _versions.remove(id);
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
