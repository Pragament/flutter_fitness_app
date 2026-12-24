import 'dart:async';
import 'package:flutter/foundation.dart';

import 'package:flutter_tts/flutter_tts.dart';
import 'package:prefs/prefs.dart';

class TTSVoice {
  String name;
  String locale;

  TTSVoice(this.name, this.locale);

  @override
  String toString() => '{name: $name, locale: $locale}';
}

/// handles everything related to TTS
class TTSHelper {
  static late FlutterTts flutterTts;

  /// TTS is available?
  static bool available = true;

  /// enable/disable TTS output
  static bool useTTS = true;

  static bool isTalking = false;

  /// list of all available voices for TTS
  static List<TTSVoice> voices = [];

  static List<String> engines = [];

  static Future<void> init() async {
    available = true;
    voices = [];
    engines = [];
    flutterTts = FlutterTts();
    if (kIsWeb) {
      await _ttsUnavailable();
      return;
    }

    // populate the list of available TTS voices
    try {
      engines = (await flutterTts.getEngines.timeout(const Duration(seconds: 5))
              as List<Object?>)
          .map((e) => e.toString())
          .toList(growable: false);

      var ttsEngine = Prefs.getString('tts_engine', "");
      if (ttsEngine == "") {
        if (engines.isNotEmpty) ttsEngine = engines.first;
      }

      if (engines.isNotEmpty) {
        if (!engines.contains(ttsEngine)) ttsEngine = engines.first;
        await Prefs.setString('tts_engine', ttsEngine);
        await flutterTts
            .setEngine(ttsEngine)
            .timeout(const Duration(seconds: 5));
      }
      final dynamic allVoices =
          await flutterTts.getVoices.timeout(const Duration(seconds: 5));
      if (allVoices is List) {
        voices = allVoices
            .whereType<Map>()
            .where((voice) =>
                voice['name'] is String &&
                voice['locale'] is String &&
                (voice['name'] as String).isNotEmpty &&
                (voice['locale'] as String).isNotEmpty)
            .map((voice) =>
                TTSVoice(voice['name'] as String, voice['locale'] as String))
            .toList();
      }
    } catch (_) {
      await _ttsUnavailable();
      return;
    }

    if (voices.isEmpty || engines.isEmpty) {
      await _ttsUnavailable();
      return;
    }

    useTTS = Prefs.getString('sound') == 'tts';

    var ttsLang = Prefs.getString('tts_lang', 'en-US');
    if (!voices.any((voice) => voice.locale == ttsLang)) {
      ttsLang = voices.first.locale;
    }
    await Prefs.setString('tts_lang', ttsLang);

    var ttsVoice = Prefs.getString('tts_voice', '');
    if (!voices
        .any((voice) => voice.name == ttsVoice && voice.locale == ttsLang)) {
      ttsVoice = voices.firstWhere((voice) => voice.locale == ttsLang).name;
      await Prefs.setString('tts_voice', ttsVoice);
    }

    flutterTts.setStartHandler(() {
      isTalking = true;
    });
    flutterTts.setCompletionHandler(() {
      isTalking = false;
    });

    try {
      await flutterTts
          .setLanguage(ttsLang)
          .timeout(const Duration(seconds: 5))
          .then((_) async {
        await flutterTts.setVolume(1.0);
        await flutterTts.setVoice({"name": ttsVoice, "locale": ttsLang});
      });
    } catch (_) {
      await _ttsUnavailable();
      return;
    }
  }

  /// called when a part of the initialization fails to disable all TTS functionality
  static Future<void> _ttsUnavailable() async {
    available = false;
    useTTS = false;
    await Prefs.setString('sound', 'beep');
  }

  static void setLanguage(String languageCode) async {
    if (!available) return;
    final matching = voices.where((voice) => voice.locale == languageCode);
    if (matching.isEmpty) return;
    await Prefs.setString("tts_lang", languageCode);
    await flutterTts.setLanguage(languageCode);

    final ttsVoice = matching.first.name;
    await Prefs.setString('tts_voice', ttsVoice);
    await flutterTts.setVoice({"name": ttsVoice, "locale": languageCode});
  }

  static void speak(String text) async {
    if (!useTTS) return;
    await flutterTts.speak(text);
  }
}
