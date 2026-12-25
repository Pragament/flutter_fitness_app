import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'storage_helper.dart';
import 'utils.dart';
import 'workout.dart';
import 'workout_import.dart';

class DefaultWorkoutDefinition {
  final String id;
  final String description;
  final Map<String, dynamic> workoutJson;
  final Map<String, dynamic> previousDetails;
  final String? previousNotes;
  DefaultWorkoutDefinition(this.id, this.description, this.workoutJson,
      {this.previousDetails = const {}, this.previousNotes});
  Workout createWorkout() =>
      parseWorkoutImport(jsonEncode(workoutJson)).single..defaultWorkoutId = id;
}

class DefaultWorkoutCatalog {
  static List<DefaultWorkoutDefinition>? _definitions;
  static Future<List<DefaultWorkoutDefinition>> load() async {
    if (_definitions != null) return _definitions!;
    final data = jsonDecode(
            await rootBundle.loadString('assets/default_workouts/catalog.json'))
        as Map<String, dynamic>;
    _definitions = (data['defaults'] as List).map((entry) {
      final value = entry as Map<String, dynamic>;
      return DefaultWorkoutDefinition(
          value['id'] as String,
          value['description'] as String,
          value['workout'] as Map<String, dynamic>,
          previousDetails:
              value['previousDetails'] as Map<String, dynamic>? ?? const {},
          previousNotes: value['previousNotes'] as String?);
    }).toList();
    return _definitions!;
  }
}

/// Default selections live on the saved workout, so hiding a template preserves
/// its title, exercise edits and order. The setup flag prevents deleted/disabled
/// defaults from being recreated merely because the library is empty.
class DefaultWorkoutLibrary {
  static const setupKey = 'default_workouts_setup_complete_v1';
  final SharedPreferences preferences;
  final Future<List<Workout>> Function() read;
  final Future<void> Function(Workout) save;

  DefaultWorkoutLibrary(
      {required this.preferences, required this.read, required this.save});

  static Future<DefaultWorkoutLibrary> open() async => DefaultWorkoutLibrary(
      preferences: await SharedPreferences.getInstance(),
      read: getAllWorkouts,
      save: (workout) => writeWorkout(workout));

  bool get setupComplete => preferences.getBool(setupKey) ?? false;
  Future<void> finishSetup() async {
    if (!await preferences.setBool(setupKey, true)) {
      throw StateError('Could not save default workout preferences.');
    }
  }

  bool shouldOfferSetup(List<Workout> saved) =>
      !setupComplete &&
      saved.every((workout) => workout.defaultWorkoutId != null);

  static bool isVisible(Workout workout) =>
      workout.defaultWorkoutId == null || workout.defaultEnabled;

  /// Enrich only unchanged built-in text; independent imports and custom
  /// movements are not rewritten. This runs once so cleared fields stay cleared.
  Future<bool> upgradeStoredInstructions(List<Workout> saved) async {
    const key = 'default_workout_instructions_v2';
    if (preferences.getBool(key) ?? false) return false;
    var changedAny = false;
    if (saved.any((w) => w.defaultWorkoutId != null)) {
      final definitions = await DefaultWorkoutCatalog.load();
      for (final workout in saved) {
        final matches =
            definitions.where((d) => d.id == workout.defaultWorkoutId);
        if (matches.isEmpty) continue;
        final definition = matches.first;
        final template = definition.createWorkout();
        final byName = {
          for (final s in template.sets)
            for (final e in s.exercises)
              if (e.name != 'Rest') e.name: e
        };
        var changed = false;
        if (workout.notes == definition.previousNotes &&
            workout.notes != template.notes) {
          workout.notes = template.notes;
          changed = true;
        }
        for (final exercise in workout.sets.expand((s) => s.exercises)) {
          final source = byName[exercise.name];
          if (source == null) continue;
          final previous = definition.previousDetails[exercise.name]
                  as Map<String, dynamic>? ??
              {};
          final customizedMovement = ['setup', 'steps'].any((field) {
            final value = exercise.details[field];
            return (value?.trim().isNotEmpty ?? false) &&
                value != previous[field] &&
                value != source.details[field];
          });
          if (customizedMovement) continue;
          for (final field in Exercise.detailLabels.keys) {
            final value = exercise.details[field];
            final replacement = source.details[field];
            if (replacement == null || replacement == value) continue;
            if (!(value?.trim().isNotEmpty ?? false) ||
                value == previous[field]) {
              exercise.setDetail(field, replacement);
              changed = true;
            }
          }
        }
        if (changed) {
          await save(workout);
          changedAny = true;
        }
      }
    }
    if (!await preferences.setBool(key, true))
      throw StateError('Could not save instruction update state.');
    return changedAny;
  }

  Future<void> applySelection(List<DefaultWorkoutDefinition> definitions,
      Map<String, bool> selection) async {
    final saved = await read();
    final occupied = saved.map((w) => Utils.removeSpecialChar(w.title)).toSet();
    var nextPosition = saved.fold<int>(
            -1,
            (maximum, workout) =>
                workout.position > maximum ? workout.position : maximum) +
        1;
    for (final definition in definitions) {
      final matches =
          saved.where((w) => w.defaultWorkoutId == definition.id).toList();
      final enabled = selection[definition.id] ?? true;
      if (matches.isNotEmpty) {
        for (final workout in matches) {
          if (workout.defaultEnabled != enabled) {
            workout.defaultEnabled = enabled;
            await save(workout);
          }
        }
        continue;
      }
      final workout = definition.createWorkout();
      final title = workout.title;
      var suffix = 2;
      while (occupied.contains(Utils.removeSpecialChar(workout.title))) {
        workout.title = '$title ($suffix)';
        suffix++;
      }
      occupied.add(Utils.removeSpecialChar(workout.title));
      workout.defaultEnabled = enabled;
      workout.position = nextPosition++;
      await save(workout);
    }
    await finishSetup();
  }
}
