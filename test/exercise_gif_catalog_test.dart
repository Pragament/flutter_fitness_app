import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:just_another_workout_timer/utils/exercise_gif_catalog.dart';
import 'package:just_another_workout_timer/utils/workout_import.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test(
      'Catalog IDs are unique and every bundled file is an animated GIF with attribution',
      () async {
    final entries = await ExerciseGifCatalog.load();
    expect(entries, isNotEmpty);
    expect(entries.map((e) => e.id).toSet().length, entries.length);
    for (final entry in entries) {
      expect(entry.fileName, '${entry.id}.gif');
      expect(entry.description, isNotEmpty);
      expect(entry.json['author'], isNotEmpty);
      expect(entry.json['licenseUrl'], startsWith('https://'));
      final data = await rootBundle.load(entry.assetPath);
      final codec = await ui.instantiateImageCodec(
          data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes));
      expect(codec.frameCount, greaterThan(1), reason: entry.id);
      codec.dispose();
    }
    final exported = jsonDecode(await ExerciseGifCatalog.exportJson());
    expect((exported['gifs'] as List).length, entries.length);
    expect(
        jsonDecode(
            await File('docs/assets/exercise-gif-catalog.json').readAsString()),
        exported,
        reason: 'The website download must match the bundled import catalog');
    expect(
        jsonDecode(
            await File('docs/assets/workout-template.json').readAsString()),
        jsonDecode(workoutTemplate));
    final exercise =
        parseWorkoutImport(workoutTemplate).single.sets.single.exercises[1];
    for (final id in exercise.availableGifIds) {
      expect(await ExerciseGifCatalog.find(id), isNotNull);
    }
    expect(await ExerciseGifCatalog.find('unknown-exercise'), isNull);
  });
}
