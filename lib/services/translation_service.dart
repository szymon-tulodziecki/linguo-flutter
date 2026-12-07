import 'dart:convert';
import 'dart:io';

import 'package:html/parser.dart' show parseFragment;

import '../data/captured_word.dart';
import '../utils/word_text.dart';
import 'study_account.dart';
import 'word_service.dart';

class MissingTranslation extends FormatException {
  const MissingTranslation(super.message);
}

class TranslationService {
  static Future<String> translate(
    String word,
    String source,
    String target,
  ) async {
    if (source == target) {
      throw const FormatException(
        'Choose different reading and target languages.',
      );
    }
    if (utf8.encode(word).length > 500) {
      throw const FormatException('Select a shorter word.');
    }
    final client = HttpClient()
      ..connectionTimeout = const Duration(seconds: 10);
    try {
      final request = await client
          .getUrl(
            Uri.https('api.mymemory.translated.net', '/get', {
              'q': word,
              'langpair': '$source|$target',
            }),
          )
          .timeout(const Duration(seconds: 12));
      final response = await request.close().timeout(
        const Duration(seconds: 12),
      );
      final raw = await response
          .transform(utf8.decoder)
          .join()
          .timeout(const Duration(seconds: 12));
      if (response.statusCode != 200) {
        throw const HttpException('Translation unavailable.');
      }
      final translated = parseResponse(jsonDecode(raw) as Map<String, dynamic>);
      validateTranslation(word, translated);
      return translated;
    } finally {
      client.close(force: true);
    }
  }

  static String parseResponse(Map<String, dynamic> json) {
    if ('${json['responseStatus']}' != '200' || json['quotaFinished'] == true) {
      throw const FormatException(
        'Translation unavailable or daily limit reached. Try again later.',
      );
    }
    final text = (json['responseData'] as Map?)?['translatedText'];
    if (text is! String || text.trim().isEmpty) {
      throw const MissingTranslation('No translation found.');
    }
    final translation = WordText.normalize(parseFragment(text).text ?? '');
    if (translation.isEmpty) {
      throw const MissingTranslation('No translation found.');
    }
    return translation;
  }

  static void validateTranslation(String original, String translated) {
    if (original.trim().toLowerCase() == translated.trim().toLowerCase()) {
      // Some cognates genuinely match, but require a manual confirmation rather
      // than silently turning an unchanged machine response into a study card.
      throw const MissingTranslation(
        'The translation matches the original. Check the languages or confirm it manually.',
      );
    }
  }

  static Future<String> translateSaved(CapturedWord word) async {
    final account = activeStudy;
    final text = await translate(
      word.word,
      word.sourceLanguage,
      word.targetLanguage,
    );
    if (!identical(account, activeStudy)) {
      throw StateError('The account changed before the translation arrived.');
    }
    await WordService.setTranslation(word, text);
    return text;
  }
}
