import 'dart:async';
import 'package:flutter/foundation.dart';

import 'package:flutter_tts/flutter_tts.dart';
import 'package:prefs/prefs.dart';
import 'workout.dart';

class TTSVoice {
  String name;
  String locale;

  TTSVoice(this.name, this.locale);

  @override
  String toString() => '{name: $name, locale: $locale}';
}

class InstructionSubtitle {
  final String field;
  final String text;
  const InstructionSubtitle(this.field, this.text);
}

class _InstructionChunk {
  final String speech;
  final InstructionSubtitle subtitle;
  _InstructionChunk(this.speech, this.subtitle);
}

/// handles everything related to TTS
class TTSHelper {
  static late FlutterTts flutterTts;

  /// TTS is available?
  static bool available = true;

  /// enable/disable TTS output
  static bool useTTS = true;

  static bool isTalking = false;
  static final instructionOwner = ValueNotifier<String?>(null);
  static final instructionSubtitle = ValueNotifier<InstructionSubtitle?>(null);
  static final List<_InstructionChunk> _instructionChunks = [];
  static int _speechGeneration = 0;
  static bool _automaticInstructions = false;
  static bool get readingAutomatically => _automaticInstructions;

  static List<String> get automaticInstructionFields =>
      Exercise.detailLabels.keys
          .where((field) => Prefs.getBool('tts_auto_$field', false))
          .toList();

  static Future<void> announceExercise(Exercise exercise) async {
    if (!available || !useTTS) return;
    final fields = automaticInstructionFields;
    final hasInstructions = fields
        .any((field) => exercise.details[field]?.trim().isNotEmpty ?? false);
    if (hasInstructions) {
      await readInstructions(exercise, fields: fields, automatic: true);
    } else {
      speak(exercise.name);
    }
  }

  static String instructionText(Exercise exercise,
          {String? field, List<String>? fields}) =>
      [
        if (field == null) exercise.name,
        for (final entry in Exercise.detailLabels.entries)
          if ((field == null || entry.key == field) &&
              (fields == null || fields.contains(entry.key)) &&
              (exercise.details[entry.key]?.trim().isNotEmpty ?? false))
            '${entry.value}. ${exercise.details[entry.key]!.trim()}',
      ].join('. ');

  static Future<bool> readInstructions(Exercise exercise,
      {String? field, List<String>? fields, bool automatic = false}) async {
    if (!available || !useTTS) return false;
    if (!exercise.details.entries.any((entry) =>
        (field == null || entry.key == field) &&
        (fields == null || fields.contains(entry.key)) &&
        (entry.value?.trim().isNotEmpty ?? false))) return false;
    final stopping = stopInstructions(stopAll: true);
    final generation = _speechGeneration;
    await stopping;
    if (generation != _speechGeneration) return false;
    var first = true;
    for (final entry in Exercise.detailLabels.entries) {
      if ((field != null && field != entry.key) ||
          (fields != null && !fields.contains(entry.key))) continue;
      var remaining = exercise.details[entry.key]?.trim() ?? '';
      while (remaining.isNotEmpty) {
        var end = remaining.length;
        if (end > 180) {
          end = remaining.lastIndexOf(' ', 180);
          if (end < 1) end = 180;
        }
        final content = remaining.substring(0, end);
        final prefix = first && field == null ? '${exercise.name}. ' : '';
        _instructionChunks.add(_InstructionChunk(
            '$prefix${entry.value}. $content',
            InstructionSubtitle(entry.value, content)));
        first = false;
        remaining = remaining.substring(end).trimLeft();
      }
    }
    _automaticInstructions = automatic;
    instructionOwner.value = exercise.id;
    return _readNextChunk(generation);
  }

  static Future<bool> _readNextChunk(int generation) async {
    if (generation != _speechGeneration || instructionOwner.value == null)
      return false;
    if (_instructionChunks.isEmpty) {
      _automaticInstructions = false;
      instructionOwner.value = null;
      instructionSubtitle.value = null;
      return true;
    }
    try {
      final chunk = _instructionChunks.removeAt(0);
      instructionSubtitle.value = chunk.subtitle;
      final result = await flutterTts.speak(chunk.speech);
      if (result == 0) {
        if (generation == _speechGeneration) _clearInstructions();
        return false;
      }
      return true;
    } catch (_) {
      if (generation == _speechGeneration) _clearInstructions();
      return false;
    }
  }

  static void _clearInstructions() {
    _speechGeneration++;
    _instructionChunks.clear();
    _automaticInstructions = false;
    instructionOwner.value = null;
    instructionSubtitle.value = null;
    isTalking = false;
  }

  static Future<void> stopInstructions({bool stopAll = false}) async {
    final wasReading = instructionOwner.value != null;
    _clearInstructions();
    if (available && (wasReading || stopAll)) {
      try {
        await flutterTts.stop();
      } catch (_) {/* Engine may have disconnected. */}
    }
  }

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
      if (instructionOwner.value != null) _readNextChunk(_speechGeneration);
    });
    flutterTts.setCancelHandler(() {
      if (instructionOwner.value != null) {
        _clearInstructions();
      } else {
        isTalking = false;
      }
    });
    flutterTts.setErrorHandler((_) => _clearInstructions());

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
    if (!available || !useTTS) return;
    // Timer announcements take priority over on-demand instructions.
    await stopInstructions();
    try {
      await flutterTts.speak(text);
    } catch (_) {
      isTalking = false;
    }
  }
}
