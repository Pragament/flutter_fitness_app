import 'dart:convert';
import 'dart:math';
import 'dart:ui' as ui;
import 'package:flutter/services.dart';

class ExerciseGifEntry {
  final Map<String, dynamic> json;
  ExerciseGifEntry(this.json);
  String get id => json['id'] as String;
  String get name => json['name'] as String;
  String get fileName => json['fileName'] as String;
  String get description => json['description'] as String;
  String get exerciseKey => json['exerciseKey'] as String? ?? id;
  String get mediaType => json['mediaType'] as String? ?? 'image/gif';
  bool get isAnimated => mediaType == 'image/gif';
  String get assetPath => 'assets/exercise_gifs/$fileName';
}

class ExerciseGifCatalog {
  static Future<List<ExerciseGifEntry>>? _entries;
  static Future<List<ExerciseGifEntry>> load() => _entries ??= _load();
  static Future<List<ExerciseGifEntry>> _load() async {
    final json = jsonDecode(
            await rootBundle.loadString('assets/exercise_gifs/catalog.json'))
        as Map<String, dynamic>;
    return (json['gifs'] as List)
        .map((entry) => ExerciseGifEntry(entry as Map<String, dynamic>))
        .toList();
  }

  /// Source-only records have no bundled asset and cannot be used for playback.
  static Future<List<Map<String, dynamic>>> sourceReferences() async {
    final data = jsonDecode(await exportJson()) as Map<String, dynamic>;
    return (data['sourceReferences'] as List? ?? [])
        .cast<Map<String, dynamic>>();
  }

  static Future<bool> canDecodeMedia(Uint8List bytes) async {
    try {
      final codec = await ui.instantiateImageCodec(bytes, targetWidth: 1);
      final valid = codec.frameCount > 0;
      codec.dispose();
      return valid;
    } catch (_) {
      return false;
    }
  }

  static final _lookups = <String, Future<ExerciseGifEntry?>>{};
  static Future<ExerciseGifEntry?> find(String id) =>
      _lookups.putIfAbsent(id, () async {
        for (final entry in await load()) {
          if (entry.id == id) return entry;
        }
        return null;
      });
  static final _assetAvailable = <String, Future<bool>>{};
  static Future<List<ExerciseGifEntry>> availableEntries(
      Iterable<String> ids) async {
    final result = <ExerciseGifEntry>[];
    for (final id in ids.toSet()) {
      final entry = await find(id);
      if (entry == null) continue;
      final available = await _assetAvailable.putIfAbsent(id, () async {
        try {
          final data = await rootBundle.load(entry.assetPath);
          return canDecodeMedia(
              data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes));
        } catch (_) {
          return false;
        }
      });
      if (available) result.add(entry);
    }
    return result;
  }

  static Future<ExerciseGifEntry?> pickRandom(Iterable<String> ids,
      {Random? random}) async {
    final available = await availableEntries(ids);
    if (available.isEmpty) return null;
    return available[(random ?? Random()).nextInt(available.length)];
  }

  static Future<String> exportJson() =>
      rootBundle.loadString('assets/exercise_gifs/catalog.json');
}
