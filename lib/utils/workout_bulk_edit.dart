import 'workout.dart';

class WorkoutBulkEdit {
  final int? durationSeconds;
  final int? setRepetitions;
  final bool includeRest;
  const WorkoutBulkEdit(
      {this.durationSeconds, this.setRepetitions, this.includeRest = false});

  static bool isRest(Exercise exercise) => const {
        'rest',
        'pause',
        'riposo',
        'dinlenme',
        'отдых',
        'repos'
      }.contains(exercise.name.trim().toLowerCase());

  void validate() {
    if (durationSeconds == null && setRepetitions == null) {
      throw const FormatException('Choose at least one value to change.');
    }
    if (durationSeconds != null &&
        (durationSeconds! < 1 || durationSeconds! > 10800)) {
      throw const FormatException('Duration must be 1–10800 seconds.');
    }
    if (setRepetitions != null &&
        (setRepetitions! < 1 || setRepetitions! > 99)) {
      throw const FormatException('Set repetitions must be 1–99.');
    }
  }

  int affectedExercises(Workout workout) => durationSeconds == null
      ? 0
      : workout.sets
          .expand((s) => s.exercises)
          .where((e) => includeRest || !isRest(e))
          .length;

  int previewDuration(Workout workout) {
    validate();
    var result = 0;
    for (final set in workout.sets) {
      var duration = 0;
      for (final e in set.exercises) {
        duration += durationSeconds != null && (includeRest || !isRest(e))
            ? durationSeconds!
            : e.duration;
      }
      result += duration * (setRepetitions ?? set.repetitions);
    }
    return result;
  }

  /// Validate the whole request before changing any exercise or set.
  BulkEditChanges apply(Workout workout) {
    validate();
    var exercises = 0;
    var sets = 0;
    for (final set in workout.sets) {
      if (setRepetitions != null && set.repetitions != setRepetitions) {
        set.repetitions = setRepetitions!;
        sets++;
      }
      if (durationSeconds != null) {
        for (final e in set.exercises) {
          if ((includeRest || !isRest(e)) && e.duration != durationSeconds) {
            e.duration = durationSeconds!;
            exercises++;
          }
        }
      }
    }
    return BulkEditChanges(exercises, sets);
  }
}

class BulkEditChanges {
  final int exercises;
  final int sets;
  const BulkEditChanges(this.exercises, this.sets);
  bool get changed => exercises > 0 || sets > 0;
}
