import 'captured_word.dart';

final _otherThanLatin = RegExp(
  r'[^\P{L}\p{Script=Latin}\p{Script=Common}\p{Script=Inherited}]',
  unicode: true,
);

final _ownAlphabets = {
  'uk': RegExp(r'\p{Script=Cyrillic}', unicode: true),
  'ja': RegExp(
    r'[\p{Script=Han}\p{Script=Hiragana}\p{Script=Katakana}]',
    unicode: true,
  ),
};

bool canBeTyped(CapturedWord word) {
  final own = _ownAlphabets[word.targetLanguage];
  return _otherThanLatin
      .allMatches(word.word)
      .every((letter) => own != null && own.hasMatch(letter[0]!));
}
