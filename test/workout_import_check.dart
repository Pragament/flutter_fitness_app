import 'dart:convert';
import '../lib/utils/workout_import.dart';

void main() {
  final workouts = parseWorkoutImport(workoutTemplate);
  if (workouts.length != 1 || workouts.single.duration != 210) {
    throw StateError('Template must round-trip with correct duration');
  }
  workouts.single.notes = 'Shared workout guidance, written once.';
  final withNotes =
      parseWorkoutImport(jsonEncode(workouts.single.toJson())).single;
  if (withNotes.notes != workouts.single.notes)
    throw StateError('Workout notes did not round-trip');
  final exercise = workouts.single.sets.single.exercises[1];
  if (exercise.availableGifIds.join(',') != 'glute-bridge,glute-bridge-cdc')
    throw StateError('Template GIF reference missing');
  if (exercise.details.values.any((value) => value == null)) {
    throw StateError('Template details were lost');
  }
  final roundTrip = parseWorkoutImport(jsonEncode(workouts.single.toJson()));
  if (roundTrip.single.sets.single.exercises[1].availableGifIds.join(',') !=
      exercise.availableGifIds.join(','))
    throw StateError('GIF reference did not round-trip');
  if (roundTrip.single.sets.single.exercises[1].steps != exercise.steps) {
    throw StateError('Exercise details did not round-trip');
  }
  final legacy = parseWorkoutImport(
      '{"title":"Legacy","sets":[{"repetitions":1,"exercises":[{"name":"Rest","duration":30}]}]}');
  if (legacy.single.notes.isNotEmpty)
    throw StateError('Legacy notes must default to empty');
  if (legacy.single.sets.single.exercises.single.hasDetails) {
    throw StateError('Legacy workout should have no details');
  }
  final single = parseWorkoutImport(jsonEncode(workouts.single.toJson()));
  if (single.single.title != 'My workout')
    throw StateError('Single import failed');
  parseWorkoutImport(workoutTemplate.replaceFirst('Warm up', 'a' * 30));
  final invalid = [
    workoutTemplate.replaceFirst('"notes": ""', '"notes": []'),
    workoutTemplate.replaceFirst('"notes": ""', '"notes": null'),
    workoutTemplate.replaceFirst(
        '"gifIds": ["glute-bridge", "glute-bridge-cdc"]',
        '"gifIds": ["../file.gif"]'),
    workoutTemplate.replaceFirst(
        '"gifIds": ["glute-bridge", "glute-bridge-cdc"]', '"gifIds": 42'),
    workoutTemplate.replaceFirst(
        '"steps": "Describe the movement in order."', '"steps": []'),
    workoutTemplate.replaceFirst('Warm up', 'a' * 31),
    'invalid JSON',
    '{"workouts": []}',
    workoutTemplate.replaceFirst('"duration": 60', '"duration": -1'),
    workoutTemplate.replaceFirst('"repetitions": 2', '"repetitions": 0'),
    workoutTemplate.replaceFirst('"version": 2', '"version": 999'),
    workoutTemplate.replaceFirst('"My workout"', '" "'),
  ];
  for (final text in invalid) {
    var rejected = false;
    try {
      parseWorkoutImport(text);
    } on FormatException {
      rejected = true;
    }
    if (!rejected) throw StateError('Invalid file accepted');
  }
  print('Import checks passed: template, single workout, and invalid files.');
}
