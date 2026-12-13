import '../data/captured_word.dart';
import '../utils/word_text.dart';

class ReaderHighlight {
  static String? resolve(CapturedWord word, List<String> chapters) {
    final anchor = word.readerOccurrence;
    if (anchor != null) return _fromAnchor(word, anchor, chapters);
    return _fromSentence(word, chapters);
  }

  static bool _wordAt(String text, int offset, String word) => WordText.tokens
      .allMatches(text)
      .takeWhile((token) => token.start <= offset)
      .any(
        (token) =>
            token.start == offset &&
            WordText.normalize(token.group(0)!) == word,
      );

  static String? _fromAnchor(
    CapturedWord word,
    String anchor,
    List<String> chapters,
  ) {
    final parts = anchor.split(':');
    if (parts.length != 2) return null;
    final chapter = int.tryParse(parts[0]);
    final offset = int.tryParse(parts[1]);
    if (chapter == null || offset == null || offset < 0) return null;
    if (chapter < 0 || chapter >= chapters.length) return null;
    return _wordAt(chapters[chapter], offset, word.word)
        ? '$chapter:$offset'
        : null;
  }

  static String? _fromSentence(CapturedWord word, List<String> chapters) {
    final sentence = word.sentence.trim();
    if (sentence.isEmpty) return null;
    final tokens = WordText.tokens
        .allMatches(sentence)
        .where((m) => WordText.normalize(m.group(0)!) == word.word)
        .toList();
    if (tokens.length != 1) return null;
    final offsetInSentence = tokens.single.start;
    final matches = _sentenceMatches(
      chapters,
      sentence,
      offsetInSentence,
      word.word,
    ).take(2).toList();
    return matches.length == 1 ? matches.single : null;
  }

  static Iterable<String> _sentenceMatches(
    List<String> chapters,
    String sentence,
    int offsetInSentence,
    String word,
  ) sync* {
    for (var chapter = 0; chapter < chapters.length; chapter++) {
      final text = chapters[chapter];
      for (final start in _sentenceStarts(text, sentence)) {
        final offset = start + offsetInSentence;
        if (_wordAt(text, offset, word)) yield '$chapter:$offset';
      }
    }
  }

  static Iterable<int> _sentenceStarts(String text, String sentence) sync* {
    var start = text.indexOf(sentence);
    while (start >= 0) {
      yield start;
      start = text.indexOf(sentence, start + 1);
    }
  }
}
