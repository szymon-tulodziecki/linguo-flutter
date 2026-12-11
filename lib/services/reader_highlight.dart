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
    final matches = [
      for (var chapter = 0; chapter < chapters.length; chapter++)
        for (final offset in _sentenceStarts(chapters[chapter], sentence))
          if (_wordAt(
            chapters[chapter],
            offset + tokens.single.start,
            word.word,
          ))
            '$chapter:${offset + tokens.single.start}',
    ];
    return matches.length == 1 ? matches.single : null;
  }

  static Iterable<int> _sentenceStarts(String text, String sentence) sync* {
    var start = text.indexOf(sentence);
    while (start >= 0) {
      yield start;
      start = text.indexOf(sentence, start + 1);
    }
  }
}
