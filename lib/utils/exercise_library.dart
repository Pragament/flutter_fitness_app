import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';
import 'default_workouts.dart';
import 'workout.dart';
import 'workout_import.dart';
import 'workout_bulk_edit.dart';

String combineLibraryNotes(Iterable<String> notes) => {
      for (final note in notes)
        ...note
            .split('\n\n')
            .where((p) => p.trim().isNotEmpty)
            .map((p) => p.trim())
    }.join('\n\n');

String exerciseCategory(Exercise exercise) {
  final explicit = exercise.category?.trim();
  if (explicit?.isNotEmpty ?? false) {
    const canonical = [
      'Seated',
      'Standing',
      'Supine',
      'Prone',
      'Side-lying',
      'Other'
    ];
    for (final name in canonical) {
      if (name.toLowerCase() == explicit!.toLowerCase()) return name;
    }
    return explicit!;
  }
  final text = '${exercise.name} ${exercise.setup ?? ''}'.toLowerCase();
  if (text.contains('side-lying') ||
      text.contains('side lying') ||
      text.contains('l side') ||
      text.contains('r side')) return 'Side-lying';
  if (text.contains('prone') ||
      text.contains('on your stomach') ||
      text.contains('on your front')) return 'Prone';
  if (text.contains('supine') || text.contains('on your back')) return 'Supine';
  if (text.contains('seated') ||
      text.contains('sitting') ||
      text.contains('sit-to-stand')) return 'Seated';
  if (text.contains('standing') ||
      text.contains('walking') ||
      text.contains('squat')) return 'Standing';
  return 'Other';
}

Map<String, dynamic> libraryExerciseJson(Exercise exercise) => exercise.toJson()
  ..remove('id')
  ..['category'] = exerciseCategory(exercise);
String libraryExerciseKey(Exercise exercise) {
  final value = libraryExerciseJson(exercise)
    ..remove('gifId')
    ..remove('gifIds');
  final ids = exercise.availableGifIds..sort();
  if (ids.isNotEmpty) value['gifIds'] = ids;
  final keys = value.keys.toList()..sort();
  return jsonEncode({for (final key in keys) key: value[key]});
}

class LibraryExercise {
  final Exercise exercise;
  final sources = <String>{};
  final notes = <String>{};
  final guidance = <String>{};
  LibraryExercise(this.exercise, String source) {
    sources.add(source);
  }
  String get key => libraryExerciseKey(exercise);
  String get category => exerciseCategory(exercise);
}

List<LibraryExercise> collectLibraryExercises(
    List<Workout> workouts, List<Exercise> custom) {
  final rows = <String, LibraryExercise>{};
  void add(Exercise exercise, String source) {
    if (WorkoutBulkEdit.isRest(exercise)) return;
    final key = libraryExerciseKey(exercise);
    final row = rows.putIfAbsent(key, () => LibraryExercise(exercise, source));
    row.sources.add(source);
  }

  for (final workout in workouts) {
    for (final exercise in workout.sets.expand((s) => s.exercises)) {
      add(exercise, workout.title);
      final row = rows[libraryExerciseKey(exercise)];
      if (workout.notes.trim().isNotEmpty) row?.notes.add(workout.notes);
      if (workout.routineGuidance?.trim().isNotEmpty ?? false)
        row?.guidance.add(workout.routineGuidance!);
    }
  }
  for (final exercise in custom) add(exercise, 'Imported library');
  return rows.values.toList()
    ..sort((a, b) => a.exercise.name.compareTo(b.exercise.name));
}

String exportExerciseLibrary(Iterable<Exercise> exercises,
        {String notes = ''}) =>
    const JsonEncoder.withIndent('  ').convert({
      'type': 'exercise-library',
      'version': 1,
      'notes': notes,
      'exercises': exercises.map(libraryExerciseJson).toList(),
    });

List<Exercise> parseExerciseLibrary(String text) {
  final dynamic data;
  try {
    data = jsonDecode(text);
  } catch (_) {
    throw const FormatException('Choose a valid exercise library JSON file.');
  }
  if (data is! Map<String, dynamic> ||
      data['type'] != 'exercise-library' ||
      data['version'] != 1 ||
      data['exercises'] is! List ||
      (data['exercises'] as List).isEmpty) {
    throw const FormatException(
        'Expected exercise-library version 1 with a non-empty exercises list.');
  }
  if (data['notes'] != null && data['notes'] is! String)
    throw const FormatException('Library notes must be text.');
  return parseWorkoutImport(jsonEncode({
    'workouts': [
      {
        'title': 'Library',
        'version': 2,
        'sets': [
          {'repetitions': 1, 'exercises': data['exercises']}
        ]
      }
    ]
  })).single.sets.single.exercises;
}

class ExerciseLibraryStore {
  final SharedPreferences preferences;
  ExerciseLibraryStore(this.preferences);
  static const _key = 'custom_exercise_library_v1';
  List<Exercise> read() {
    final raw = preferences.getString(_key);
    return raw == null ? [] : parseExerciseLibrary(raw);
  }

  String get notes {
    final raw = preferences.getString(_key);
    return raw == null ? '' : (jsonDecode(raw)['notes'] as String? ?? '');
  }

  Future<int> merge(List<Exercise> incoming, {String notes = ''}) async {
    final rows = {for (final e in read()) libraryExerciseKey(e): e};
    final before = rows.length;
    for (final e in incoming) rows.putIfAbsent(libraryExerciseKey(e), () => e);
    if (!await preferences.setString(
        _key,
        exportExerciseLibrary(rows.values,
            notes: combineLibraryNotes([this.notes, notes]))))
      throw StateError('Could not save exercise library.');
    return rows.length - before;
  }
}

Future<List<Workout>> libraryDefaults() async =>
    (await DefaultWorkoutCatalog.load()).map((d) => d.createWorkout()).toList();

Workout quickWorkout(List<Exercise> ordered,
    {String title = 'Quick workout',
    int restSeconds = 5,
    String notes = '',
    String? routineGuidance}) {
  if (ordered.isEmpty)
    throw const FormatException('Select at least one exercise.');
  return Workout(
      title: title,
      notes: notes,
      routineGuidance: routineGuidance,
      sets: [
        Set(exercises: [
          for (final exercise in ordered) ...[
            Exercise.fromJson(exercise.toJson())..id = const Uuid().v4(),
            if (restSeconds > 0) Exercise(name: 'Rest', duration: restSeconds),
          ]
        ])
      ]);
}
