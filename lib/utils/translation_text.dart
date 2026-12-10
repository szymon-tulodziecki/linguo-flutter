import 'word_text.dart';

const _maxWords = 5;
final _aside = RegExp(r'\([^)]*\)|\[[^\]]*\]|\{[^}]*\}');
final _noise = RegExp(r'[\d_@#<>{}=\\|*~^+]|https?:|www\.');
final _digit = RegExp(r'\d');

String? cleanTranslation(String word, String text) {
  final keepsDigits = _digit.hasMatch(word);
  final parts = text
      .replaceAll(_aside, ' ')
      .split(RegExp(r'\s+'))
      .where((part) => part.isNotEmpty)
      .where((part) => keepsDigits || !_noise.hasMatch(part))
      .toList();
  final cleaned = WordText.normalize(parts.join(' '));
  return cleaned.isEmpty || parts.length > _maxWords ? null : cleaned;
}
