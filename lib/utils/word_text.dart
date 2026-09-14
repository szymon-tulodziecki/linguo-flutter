/// One shared spelling policy for reader captures, storage and duplicate keys.
class WordText {
  static final tokens = RegExp(
    r"[\p{L}\p{M}][\p{L}\p{M}\p{N}]*(?:['’\-‑][\p{L}\p{M}\p{N}]+)*",
    unicode: true,
  );
  static String normalize(String value) => value
      .trim()
      .replaceAll(
        RegExp(r'^[^\p{L}\p{M}\p{N}]+|[^\p{L}\p{M}\p{N}]+$', unicode: true),
        '',
      )
      .replaceAll('’', "'")
      .replaceAll('‑', '-')
      .toLowerCase();
  static bool isValid(String value) {
    final normalized = normalize(value);
    final match = tokens.firstMatch(normalized);
    return match != null && match.start == 0 && match.end == normalized.length;
  }
}
