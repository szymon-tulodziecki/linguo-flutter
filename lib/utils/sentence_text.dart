import 'word_text.dart';

const longestStudySentence = 20;
const _longestJapaneseSentence = 40;
const _closers = '"\'”“’»›)]」』';
const _titles =
    'mr|mrs|ms|dr|prof|st|vs|capt|col|gen|lt|sgt|rev|hon|messrs|jr|sr|cf|'
    'ul|al|św|płk|kpt|mjr|ks|inż|mgr|hab|np|tj|tzn|tzw|wg|'
    'bzw|ca|evtl|ggf|hr|fr|sra|srta|dña|ud|uds|mme|mlle|sig|dott|avv|dra|'
    'im|pl|hl|вул|проф';
final _capitalized = RegExp(
  r'(?:^|[^\p{L}])(?:Mt|Sen|Rep|Gov)$',
  unicode: true,
);
final _abbreviation = RegExp(
  '(?:^|[^\\p{L}])(?:$_titles)\$',
  unicode: true,
  caseSensitive: false,
);
final _initial = RegExp(
  r'(?:^|[^\p{L}])(?!I)\p{Lu}$|(?:^|[^\p{L}])\p{L}\.\s?\p{L}$',
  unicode: true,
);
final _letter = RegExp(r'(?:^|[^\p{L}])\p{Ll}$', unicode: true);
final _nextInitial = RegExp(r'\s?\p{L}\.', unicode: true);
final _numbered = RegExp(
  r'(?:^|[^\p{L}])(?:no|nr|vol|fig|pp?|ch|art|str|núm|n|ok|godz|tel|jan|feb|mar|apr|aug|sept?|oct|nov|dec)$',
  caseSensitive: false,
  unicode: true,
);
final _number = RegExp(r'\s?\d');
final _lowercase = RegExp(r'\p{Ll}', unicode: true);
final _start = RegExp(
  r'''^["'“”‘’„«»‹›「『—–¿¡(\[\s]*[\p{Lu}\p{Lo}\p{N}]''',
  unicode: true,
);
final _ending = RegExp(r'''[.!?…。！？]["'”“’»«›‹)\]」』]*$''');

int? _boundaryAfter(String text, int index) {
  final mark = text[index];
  if (mark == '\n') return index + 1;
  final fullWidth = '。！？'.contains(mark);
  if (!fullWidth && !'.!?…'.contains(mark)) return null;
  var end = index + 1;
  while (end < text.length && _closers.contains(text[end])) {
    end++;
  }
  if (end == text.length || fullWidth) return end;
  if (text[end].trim().isNotEmpty) return null;
  if (text[end] == '\n') return end;
  final next = text.substring(end, (end + 4).clamp(0, text.length)).trimLeft();
  if (next.isNotEmpty && _lowercase.matchAsPrefix(next) != null) return null;
  if (mark == '.' && _isAbbreviated(text, index)) return null;
  return end;
}

bool _isAbbreviated(String text, int index) {
  final before = text.substring((index - 10).clamp(0, index), index);
  final after = text.substring(
    index + 1,
    (index + 5).clamp(index + 1, text.length),
  );
  return _abbreviation.hasMatch(before) ||
      _capitalized.hasMatch(before) ||
      _initial.hasMatch(before) ||
      (_letter.hasMatch(before) && _nextInitial.matchAsPrefix(after) != null) ||
      (_numbered.hasMatch(before) && _number.matchAsPrefix(after) != null);
}

String sentenceAround(String text, int start, int end) {
  var from = text.lastIndexOf('\n', start) + 1;
  var to = text.length;
  for (var index = from; index < text.length; index++) {
    final boundary = _boundaryAfter(text, index);
    if (boundary == null) continue;
    if (boundary <= start) {
      from = boundary;
    } else if (boundary >= end) {
      to = boundary;
      break;
    }
  }
  return _withoutLoneQuote(text.substring(from, to).trim());
}

final _quote = RegExp('["“”„«»‹›「」『』]');

String _withoutLoneQuote(String sentence) {
  final quotes = _quote.allMatches(sentence).toList();
  if (quotes.length != 1) return sentence;
  final quote = quotes.single;
  return quote.start == 0 || quote.end == sentence.length
      ? sentence.replaceRange(quote.start, quote.end, '').trim()
      : sentence;
}

final _unspaced = RegExp(
  r'[\p{Script=Han}\p{Script=Hiragana}\p{Script=Katakana}]',
  unicode: true,
);

List<Match> occurrencesOf(String word, String sentence) =>
    _unspaced.hasMatch(word)
    ? word.allMatches(sentence).toList()
    : [
        for (final match in WordText.tokens.allMatches(sentence))
          if (WordText.normalize(match.group(0)!) == WordText.normalize(word))
            match,
      ];

bool isCompleteSentence(String sentence, String language) {
  final text = sentence.trim();
  if (!_ending.hasMatch(text) || !_start.hasMatch(text)) return false;
  if (text.endsWith('.') && _isAbbreviated(text, text.length - 1)) {
    return false;
  }
  if (language == 'ja') {
    return text.length >= 6 && text.length <= _longestJapaneseSentence;
  }
  final words = WordText.tokens.allMatches(text).length;
  return words >= 3 &&
      words <= longestStudySentence &&
      text != text.toUpperCase();
}

String clipAround(String sentence, String word, int length) {
  if (sentence.length <= length) return sentence;
  final found = occurrencesOf(word, sentence).firstOrNull?.start ?? 0;
  final from = (found - length ~/ 2).clamp(0, sentence.length - length);
  return sentence.substring(from, from + length);
}

String excerptAround(String sentence, String word, int length) {
  if (sentence.length <= length) return sentence;
  final found = occurrencesOf(word, sentence).firstOrNull;
  final start = found?.start ?? 0;
  final end = found?.end ?? 0;
  var from = (start - (length - (end - start)) ~/ 2).clamp(
    0,
    sentence.length - length,
  );
  var to = from + length;
  if (from > 0) {
    final space = sentence.indexOf(' ', from);
    from = space == -1 || space >= start ? start : space + 1;
  }
  if (to < sentence.length) {
    final space = sentence.lastIndexOf(' ', to);
    final fallback = end > 0 ? end : to;
    to = space <= end ? fallback : space;
  }
  return '${from > 0 ? '…' : ''}${sentence.substring(from, to)}'
      '${to < sentence.length ? '…' : ''}';
}
