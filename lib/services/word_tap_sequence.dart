import 'dart:async';

/// Three completed taps on the same occurrence; drags and mode changes reset it.
class WordTapSequence {
  Timer? _expiry;
  String? _occurrence;
  int _count = 0;

  bool tap(String occurrence) {
    if (_occurrence != occurrence) reset();
    _occurrence = occurrence;
    _expiry?.cancel();
    if (++_count == 3) {
      reset();
      return true;
    }
    _expiry = Timer(const Duration(milliseconds: 450), reset);
    return false;
  }

  void reset() {
    _expiry?.cancel();
    _expiry = null;
    _occurrence = null;
    _count = 0;
  }
}
