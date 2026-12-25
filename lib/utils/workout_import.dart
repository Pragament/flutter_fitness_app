import 'dart:convert';
import 'workout.dart';

const workoutTemplate = '''{
  "workouts": [
    {
      "title": "My workout",
      "notes": "",
      "version": 2,
      "sets": [
        {
          "repetitions": 2,
          "exercises": [
            {"name": "Warm up", "duration": 60},
            {
              "name": "Glute bridge",
              "gifIds": ["glute-bridge", "glute-bridge-cdc"],
              "duration": 30,
              "setup": "Describe the starting position and equipment.",
              "steps": "Describe the movement in order.",
              "formCues": "Add technique reminders.",
              "commonMistakes": "Describe mistakes to avoid.",
              "setsAndReps": "Add optional sets and reps guidance.",
              "makingItHarder": "Describe an optional progression."
            },
            {"name": "Rest", "duration": 15}
          ]
        }
      ]
    }
  ]
}''';

const workoutAiPrompt =
    '''Use the uploaded workout-template.json as the exact JSON structure for my workout request below.

Return only valid JSON, without Markdown fences, comments, or explanatory text. Keep the top-level "workouts" array. Each workout must have a non-empty "title", a text "notes" field, "version": 2, and at least one set. Put guidance that applies to the whole workout once in "notes"; use "notes": "" if none is needed. Keep exercise fields specific to that movement. Do not repeat generic statements such as "Progress only with clinician clearance and stable symptoms.", "Stop for new or increasing leg pain, numbness or weakness.", or "timer is a maximum, not a target." in each exercise. If relevant to my request, place such shared guidance once in the workout's "notes" instead. Do not invent or pad exercises with generic cautions. Each set must have a positive integer "repetitions" and at least one exercise. Each exercise must have a non-empty "name" of at most 30 characters, including spaces and punctuation, and a positive integer "duration" in seconds. Shorten long exercise names without losing their meaning. Represent rest periods as separate exercises named "Rest". Each exercise may have an optional "category" (for example "Seated", "Standing", "Supine", "Prone", or "Side-lying") and an optional "imageUrl" containing a direct HTTPS image or GIF URL that I have permission to use. Remote images require internet access. Each exercise may optionally include these text fields: "setup", "steps", "formCues", "commonMistakes", "setsAndReps", and "makingItHarder". Use plain text strings with line breaks for multiple steps or cues; omit fields when not needed. The "setsAndReps" field is descriptive guidance only; actual timer repetition is controlled by the set's "repetitions". If an exercise matches an entry in the uploaded exercise-gif-catalog.json, set optional "gifIds" to an array of matching catalog IDs, for example ["glute-bridge", "glute-bridge-cdc"]. Include multiple IDs only for the same movement and body position; the app randomly chooses one available image or GIF per exercise visit. Legacy single "gifId" is also accepted. Omit media references when no matching movement or clearly labelled anatomical illustration is available; do not invent IDs or substitute weighted or machine variants. Only use bundled catalog IDs; sourceReferences are permission-pending links, not usable media IDs. For movement demos, match the body position as well as the movement: a seated ankle GIF is not a prone, side-lying or supine demonstration, and a bridge march is not supine marching with the pelvis on the floor. Images and GIFs are general movement illustrations, not postoperative guidance. Do not add exercise IDs, position fields, or other fields. Replace the example workout rather than including it. Check all exercise names and the JSON syntax before responding.

My workout request:
[Describe the workout, exercises, timing, rest periods, and repetitions here.]
''';

List<Workout> parseWorkoutImport(String text) {
  try {
    final data = jsonDecode(text);
    final entries = data is Map<String, dynamic> && data.containsKey('workouts')
        ? data['workouts']
        : [data];
    if (entries is! List || entries.isEmpty) {
      throw const FormatException('Include at least one workout.');
    }
    for (final entry in entries) {
      if (entry is! Map<String, dynamic> ||
          entry['title'] is! String ||
          (entry['title'] as String).trim().isEmpty ||
          entry['sets'] is! List ||
          (entry['sets'] as List).isEmpty) {
        throw const FormatException(
            'Each workout needs a title and at least one set.');
      }
      if (entry.containsKey('notes') && entry['notes'] is! String) {
        throw const FormatException('Workout notes must be text.');
      }
      if (entry['routineGuidance'] != null &&
          entry['routineGuidance'] is! String) {
        throw const FormatException('Reps and holds guidance must be text.');
      }
      final version = entry['version'] ?? 1;
      if (version is! int || version < 1 || version > Workout.fileVersion) {
        throw const FormatException('Unsupported workout version.');
      }
      for (final set in entry['sets']) {
        if (set is! Map<String, dynamic> ||
            set['repetitions'] is! int ||
            (set['repetitions'] as int) < 1 ||
            set['exercises'] is! List ||
            (set['exercises'] as List).isEmpty) {
          throw const FormatException(
              'Each set needs positive repetitions and at least one exercise.');
        }
        for (final exercise in set['exercises']) {
          if (exercise is! Map<String, dynamic> ||
              exercise['name'] is! String ||
              (exercise['name'] as String).trim().isEmpty ||
              exercise['duration'] is! int ||
              (exercise['duration'] as int) < 1) {
            throw const FormatException(
                'Each exercise needs a name and a positive duration in seconds.');
          }
          if (exercise['category'] != null &&
              (exercise['category'] is! String ||
                  (exercise['category'] as String).length > 60)) {
            throw const FormatException(
                'Category must be text of at most 60 characters.');
          }
          final imageUrl = exercise['imageUrl'];
          if (imageUrl != null &&
              (imageUrl is! String || !validExerciseImageUrl(imageUrl))) {
            throw const FormatException(
                'imageUrl must be an absolute HTTPS image URL without credentials.');
          }
          final gifId = exercise['gifId'];
          if (gifId != null &&
              (gifId is! String ||
                  !RegExp(r'^[a-z0-9]+(?:-[a-z0-9]+)*$').hasMatch(gifId))) {
            throw const FormatException(
                'gifId must be an ID from the image/GIF catalog.');
          }
          final gifIds = exercise['gifIds'];
          if (gifIds != null &&
              (gifIds is! List ||
                  gifIds.any((id) =>
                      id is! String ||
                      !RegExp(r'^[a-z0-9]+(?:-[a-z0-9]+)*$').hasMatch(id)))) {
            throw const FormatException(
                'gifIds must be an array of image/GIF catalog IDs.');
          }
          for (final field in Exercise.detailLabels.keys) {
            if (exercise[field] != null && exercise[field] is! String) {
              throw FormatException(
                  '${Exercise.detailLabels[field]} must be text.');
            }
          }
          if ((exercise['name'] as String).runes.length > 30) {
            throw const FormatException(
                'Exercise names must be 30 characters or fewer, including spaces and punctuation.');
          }
        }
      }
    }
    return entries.map((entry) {
      final workout = Workout.fromJson(
          Map<String, dynamic>.from(entry as Map<String, dynamic>)
            ..remove('defaultWorkoutId')
            ..remove('defaultEnabled'));
      workout.title = workout.title.trim();
      workout.version = Workout.fileVersion;
      workout.position = -1;
      return workout;
    }).toList();
  } on FormatException {
    rethrow;
  } catch (_) {
    throw const FormatException(
        'Invalid workout file. Use the JSON template below.');
  }
}

/// Only explicit HTTPS resources are accepted; never file/data/script URLs.
bool validExerciseImageUrl(String value) {
  final uri = Uri.tryParse(value);
  return uri != null &&
      uri.scheme == 'https' &&
      uri.host.isNotEmpty &&
      uri.userInfo.isEmpty &&
      value.length <= 4096;
}
