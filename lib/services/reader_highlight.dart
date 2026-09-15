import '../data/captured_word.dart';
import '../utils/word_text.dart';

/// Resolves one saved occurrence, never every spelling match in the book.
class ReaderHighlight {
  static String? resolve(CapturedWord word, List<String> chapters) {
    final anchor = word.readerOccurrence;
    if (anchor != null) {
      final parts = anchor.split(':');
      if (parts.length != 2) return null;
      final chapter = int.tryParse(parts[0]);
      final offset = int.tryParse(parts[1]);
      if (chapter == null ||
          offset == null ||
          chapter < 0 ||
          chapter >= chapters.length ||
          offset < 0) {
        return null;
      }
      for (final token in WordText.tokens.allMatches(chapters[chapter])) {
        if (token.start > offset) break;
        if (token.start == offset &&
            WordText.normalize(token.group(0)!) == word.word) {
          return '$chapter:$offset';
        }
      }
      return null; // Changed source: do not move a known mark to a guess.
    }

    // Older records only stored the sentence. Recover only a unique match.
    final sentence = word.sentence.trim();
    if (sentence.isEmpty) return null;
    final tokens = WordText.tokens
        .allMatches(sentence)
        .where((m) => WordText.normalize(m.group(0)!) == word.word)
        .toList();
    if (tokens.length != 1) return null;
    String? found;
    for (var chapter = 0; chapter < chapters.length; chapter++) {
      final text = chapters[chapter];
      var start = text.indexOf(sentence);
      while (start >= 0) {
        final offset = start + tokens.single.start;
        final isWholeToken = WordText.tokens
            .allMatches(text)
            .any(
              (m) =>
                  m.start == offset &&
                  WordText.normalize(m.group(0)!) == word.word,
            );
        if (isWholeToken) {
          if (found != null) return null;
          found = '$chapter:$offset';
        }
        start = text.indexOf(sentence, start + 1);
      }
    }
    return found;
  }
}
