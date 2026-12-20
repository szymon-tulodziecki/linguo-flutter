class WordText {
  static final tokens = RegExp(
    r"[\p{L}\p{M}][\p{L}\p{M}\p{N}]*(?:['’\-‑][\p{L}\p{M}\p{N}]+)*",
    unicode: true,
  );
  static final _content = RegExp(r'[\p{L}\p{M}\p{N}]', unicode: true);
  static final _leading = RegExp(r'^[^\p{L}\p{M}\p{N}]+', unicode: true);
  static final _trailing = RegExp(r'[^\p{L}\p{M}\p{N}]+$', unicode: true);

  static bool hasContent(String value) => _content.hasMatch(value);

  static String normalize(String value) => value
      .trim()
      .replaceFirst(_leading, '')
      .replaceFirst(_trailing, '')
      .replaceAll('’', "'")
      .replaceAll('‑', '-')
      .toLowerCase();
  static bool isValid(String value) {
    final normalized = normalize(value);
    final match = tokens.firstMatch(normalized);
    return match != null && match.start == 0 && match.end == normalized.length;
  }
}
