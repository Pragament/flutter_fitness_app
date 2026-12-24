// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'workout.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

Workout _$WorkoutFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const ['title', 'sets'],
  );
  return Workout(
    title: json['title'] as String? ?? 'Workout',
    notes: json['notes'] as String? ?? '',
    sets: (json['sets'] as List<dynamic>?)
        ?.map((e) => Set.fromJson(e as Map<String, dynamic>))
        .toList(),
    version: (json['version'] as num?)?.toInt() ?? 1,
    position: (json['position'] as num?)?.toInt() ?? -1,
  );
}

Map<String, dynamic> _$WorkoutToJson(Workout instance) => <String, dynamic>{
      'title': instance.title,
      'notes': instance.notes,
      'sets': instance.sets.map((e) => e.toJson()).toList(),
      'version': instance.version,
      'position': instance.position,
    };

Set _$SetFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const ['repetitions', 'exercises'],
  );
  return Set(
    id: json['id'] as String?,
    repetitions: (json['repetitions'] as num?)?.toInt() ?? 1,
    exercises: (json['exercises'] as List<dynamic>?)
        ?.map((e) => Exercise.fromJson(e as Map<String, dynamic>))
        .toList(),
  );
}

Map<String, dynamic> _$SetToJson(Set instance) => <String, dynamic>{
      'repetitions': instance.repetitions,
      'id': instance.id,
      'exercises': instance.exercises.map((e) => e.toJson()).toList(),
    };

Exercise _$ExerciseFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const ['name', 'duration'],
  );
  return Exercise(
    id: json['id'] as String?,
    name: json['name'] as String? ?? 'Exercise',
    duration: (json['duration'] as num?)?.toInt() ?? 30,
    gifId: json['gifId'] as String?,
    setup: json['setup'] as String?,
    steps: json['steps'] as String?,
    formCues: json['formCues'] as String?,
    commonMistakes: json['commonMistakes'] as String?,
    setsAndReps: json['setsAndReps'] as String?,
    makingItHarder: json['makingItHarder'] as String?,
  );
}

Map<String, dynamic> _$ExerciseToJson(Exercise instance) {
  final val = <String, dynamic>{
    'name': instance.name,
    'id': instance.id,
    'duration': instance.duration,
  };

  void writeNotNull(String key, dynamic value) {
    if (value != null) {
      val[key] = value;
    }
  }

  writeNotNull('gifId', instance.gifId);
  writeNotNull('setup', instance.setup);
  writeNotNull('steps', instance.steps);
  writeNotNull('formCues', instance.formCues);
  writeNotNull('commonMistakes', instance.commonMistakes);
  writeNotNull('setsAndReps', instance.setsAndReps);
  writeNotNull('makingItHarder', instance.makingItHarder);
  return val;
}

Backup _$BackupFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const ['workouts'],
  );
  return Backup(
    workouts: (json['workouts'] as List<dynamic>)
        .map((e) => Workout.fromJson(e as Map<String, dynamic>))
        .toList(),
  );
}

Map<String, dynamic> _$BackupToJson(Backup instance) => <String, dynamic>{
      'workouts': instance.workouts.map((e) => e.toJson()).toList(),
    };
