import 'dart:convert';
import 'package:flutter/services.dart';

class ExerciseGifEntry {
  final Map<String, dynamic> json;
  ExerciseGifEntry(this.json);
  String get id => json['id'] as String;
  String get name => json['name'] as String;
  String get fileName => json['fileName'] as String;
  String get description => json['description'] as String;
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

  static final _lookups = <String, Future<ExerciseGifEntry?>>{};
  static Future<ExerciseGifEntry?> find(String id) =>
      _lookups.putIfAbsent(id, () async {
        for (final entry in await load()) {
          if (entry.id == id) return entry;
        }
        return null;
      });
  static Future<String> exportJson() =>
      rootBundle.loadString('assets/exercise_gifs/catalog.json');
}
