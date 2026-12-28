import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';

enum SpeechResult { spoken, noVoice, failed }

class WordSpeaker {
  WordSpeaker._();

  static final instance = WordSpeaker._();
  static const _timeout = Duration(seconds: 10);
  late final _voice = FlutterTts()
    ..setStartHandler(() => _finish(SpeechResult.spoken))
    ..setCancelHandler(() => _finish(SpeechResult.spoken))
    ..setErrorHandler((_) => _finish(SpeechResult.failed));
  Completer<SpeechResult>? _speaking;

  static bool get supported =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  Future<SpeechResult> speak(String text, String language) async {
    try {
      if (!await _choose(language).timeout(_timeout)) {
        return SpeechResult.noVoice;
      }
      _finish(SpeechResult.spoken);
      final speaking = _speaking = Completer();
      await _voice.speak(text).timeout(_timeout);
      return await speaking.future.timeout(_timeout);
    } catch (_) {
      return SpeechResult.failed;
    }
  }

  void _finish(SpeechResult result) {
    final speaking = _speaking;
    if (speaking != null && !speaking.isCompleted) speaking.complete(result);
  }

  Future<bool> _choose(String language) async {
    final engine = await _voice.getDefaultEngine as String?;
    if (await _voice.setLanguage(language) == 1) return true;
    if (engine == null || engine.isEmpty) return false;
    await _voice.setEngine(engine);
    return await _voice.setLanguage(language) == 1;
  }
}
