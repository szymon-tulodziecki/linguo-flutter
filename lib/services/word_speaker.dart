import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';

class WordSpeaker {
  WordSpeaker._();

  static final instance = WordSpeaker._();
  static const _timeout = Duration(seconds: 10);
  late final _voice = FlutterTts();

  static bool get supported =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  Future<bool> speak(String text, String language) async {
    try {
      final available = await _voice.setLanguage(language).timeout(_timeout);
      if (available != 1) return false;
      return await _voice.speak(text).timeout(_timeout) == 1;
    } catch (_) {
      return false;
    }
  }
}
