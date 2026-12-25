import 'package:json_annotation/json_annotation.dart';
import 'package:uuid/uuid.dart';

part 'workout.g.dart';

@JsonSerializable(explicitToJson: true)
class Workout {
  static const fileVersion = 2;

  Workout({
    this.title = 'Workout',
    this.notes = '',
    this.routineGuidance,
    this.defaultWorkoutId,
    this.defaultEnabled = true,
    List<Set>? sets,
    this.version = fileVersion,
    this.position = -1,
  }) {
    this.sets = sets ?? [Set()];
  }

  @JsonKey(required: true)
  String title;
  @JsonKey(defaultValue: '')
  String notes;
  @JsonKey(includeIfNull: false)
  String? routineGuidance;
  @JsonKey(includeIfNull: false)
  String? defaultWorkoutId;
  @JsonKey(defaultValue: true)
  bool defaultEnabled;

  @JsonKey(required: true)
  late List<Set> sets;

  @JsonKey(defaultValue: 1)
  int version;

  @JsonKey(defaultValue: -1)
  int position;

  int get duration {
    var duration = 0;

    sets.forEach((set) => duration += set.duration);

    return duration;
  }

  /// remove sets without any exercises
  void cleanUp() {
    sets.removeWhere((set) => set.exercises.isEmpty);
  }

  factory Workout.fromJson(Map<String, dynamic> json) =>
      _$WorkoutFromJson(json);
  Map<String, dynamic> toJson() => _$WorkoutToJson(this);
}

@JsonSerializable(explicitToJson: true)
class Set {
  Set({
    String? id,
    this.repetitions = 1,
    List<Exercise>? exercises,
  }) {
    this.id = id ?? const Uuid().v4();
    this.exercises = exercises ?? [Exercise()];
  }

  @JsonKey(required: true)
  int repetitions;

  @JsonKey()
  late String id;

  @JsonKey(required: true)
  late List<Exercise> exercises;

  int get duration {
    var duration = 0;

    exercises.forEach((exercise) => duration += exercise.duration);

    return duration * repetitions;
  }

  factory Set.fromJson(Map<String, dynamic> json) => _$SetFromJson(json);
  Map<String, dynamic> toJson() => _$SetToJson(this);
}

@JsonSerializable(explicitToJson: true)
class Exercise {
  Exercise(
      {String? id,
      this.name = 'Exercise',
      this.duration = 30,
      this.category,
      this.imageUrl,
      this.gifId,
      this.gifIds,
      this.setup,
      this.steps,
      this.formCues,
      this.commonMistakes,
      this.setsAndReps,
      this.makingItHarder}) {
    this.id = id ?? const Uuid().v4();
  }

  @JsonKey(required: true)
  String name;

  @JsonKey()
  late String id;

  @JsonKey(required: true, defaultValue: 30)
  int duration;

  @JsonKey(includeIfNull: false)
  String? category;

  @JsonKey(includeIfNull: false)
  String? imageUrl;

  @JsonKey(includeIfNull: false)
  String? gifId;

  @JsonKey(includeIfNull: false)
  List<String>? gifIds;

  /// Merge legacy and multiple references without weighting duplicate IDs.
  @JsonKey(includeFromJson: false, includeToJson: false)
  List<String> get availableGifIds => <String>{
        if (gifId?.trim().isNotEmpty ?? false) gifId!.trim(),
        for (final id in gifIds ?? const <String>[])
          if (id.trim().isNotEmpty) id.trim(),
      }.toList();

  @JsonKey(includeIfNull: false)
  String? setup;
  @JsonKey(includeIfNull: false)
  String? steps;
  @JsonKey(includeIfNull: false)
  String? formCues;
  @JsonKey(includeIfNull: false)
  String? commonMistakes;
  @JsonKey(includeIfNull: false)
  String? setsAndReps;
  @JsonKey(includeIfNull: false)
  String? makingItHarder;

  static const detailLabels = {
    'setup': 'Setup',
    'steps': 'Steps',
    'formCues': 'Form cues',
    'commonMistakes': 'Common mistakes',
    'setsAndReps': 'Sets and reps',
    'makingItHarder': 'Making it harder',
  };

  Map<String, String?> get details => {
        'setup': setup,
        'steps': steps,
        'formCues': formCues,
        'commonMistakes': commonMistakes,
        'setsAndReps': setsAndReps,
        'makingItHarder': makingItHarder,
      };

  bool get hasDetails =>
      (imageUrl?.isNotEmpty ?? false) ||
      availableGifIds.isNotEmpty ||
      details.values.any((value) => value?.trim().isNotEmpty ?? false);

  void setDetail(String field, String value) {
    final text = value.trim().isEmpty ? null : value;
    switch (field) {
      case 'setup':
        setup = text;
        break;
      case 'steps':
        steps = text;
        break;
      case 'formCues':
        formCues = text;
        break;
      case 'commonMistakes':
        commonMistakes = text;
        break;
      case 'setsAndReps':
        setsAndReps = text;
        break;
      case 'makingItHarder':
        makingItHarder = text;
        break;
    }
  }

  factory Exercise.fromJson(Map<String, dynamic> json) =>
      _$ExerciseFromJson(json);
  Map<String, dynamic> toJson() => _$ExerciseToJson(this);
}

@JsonSerializable(explicitToJson: true)
class Backup {
  @JsonKey(required: true)
  List<Workout> workouts;

  Backup({required this.workouts});

  factory Backup.fromJson(Map<String, dynamic> json) => _$BackupFromJson(json);
  Map<String, dynamic> toJson() => _$BackupToJson(this);
}
