import 'package:flutter_tts/flutter_tts.dart';

class VoiceService {
  static final FlutterTts _tts = FlutterTts();
  static bool _isSilent = false;

  static Future<void> initialize() async {
    await _tts.setLanguage("en-US");
    await _tts.setSpeechRate(0.5);
    await _tts.setVolume(1.0);
    await _tts.setPitch(1.0);
  }

  static void setSilence(bool silent) {
    _isSilent = silent;
  }

  static Future<void> speak(String text) async {
    if (_isSilent) return;
    await _tts.speak(text);
  }

  static Future<void> stop() async {
    await _tts.stop();
  }
}
