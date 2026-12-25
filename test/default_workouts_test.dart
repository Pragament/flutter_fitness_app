import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:just_another_workout_timer/utils/default_workouts.dart';
import 'package:just_another_workout_timer/utils/workout.dart';
import 'package:just_another_workout_timer/utils/workout_import.dart';

class MemoryWorkouts {
  final items = <String, Workout>{};
  Future<List<Workout>> read() async =>
      items.values.map((w) => Workout.fromJson(w.toJson())).toList();
  Future<void> save(Workout workout) async {
    items[workout.title] = Workout.fromJson(workout.toJson());
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late MemoryWorkouts storage;
  late DefaultWorkoutLibrary library;
  late List<DefaultWorkoutDefinition> definitions;
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    storage = MemoryWorkouts();
    library = DefaultWorkoutLibrary(
        preferences: await SharedPreferences.getInstance(),
        read: storage.read,
        save: storage.save);
    definitions = await DefaultWorkoutCatalog.load();
  });

  test(
      'Bundled list preserves all positions, both sides, dose ranges and timer/rest choices',
      () {
    expect(definitions.length, 4);
    expect(definitions.map((d) => d.id).toSet().length, 4);
    final full = definitions.first.createWorkout();
    expect(
        full.sets
            .map((s) => s.exercises.where((e) => e.name != 'Rest').length)
            .toList(),
        [7, 10, 11]);
    expect(full.routineGuidance, contains('5–10 reps'));
    expect(full.routineGuidance, contains('1–2 sets'));
    expect(full.routineGuidance, contains('3–5 seconds'));
    expect(full.notes, contains('surgeon or physiotherapist'));
    for (final definition in definitions) {
      final workout = definition.createWorkout();
      for (final set in workout.sets) {
        expect(set.repetitions, 1);
        for (var i = 0; i < set.exercises.length; i++) {
          final e = set.exercises[i];
          expect(e.name.runes.length, lessThanOrEqualTo(30));
          expect(e.duration, i.isEven ? 30 : 5);
          if (i.isOdd) expect(e.name, 'Rest');
          if (e.name.contains('ankle') || e.name.contains('Ankle'))
            expect(e.availableGifIds, isEmpty);
        }
      }
    }
  });

  test(
      'Fresh setup defaults all on and does not recreate an empty library after completion',
      () async {
    expect(library.shouldOfferSetup([]), isTrue);
    await library.applySelection(definitions, {});
    expect(library.setupComplete, isTrue);
    expect((await storage.read()).where(DefaultWorkoutLibrary.isVisible).length,
        4);
    expect(library.shouldOfferSetup([]), isFalse);
    await library.applySelection(definitions, {});
    expect(storage.items.length, 4);
  });

  test(
      'Disabling all persists and re-enabling preserves edits and renamed workouts',
      () async {
    await library.applySelection(definitions, {});
    final edited = (await storage.read()).first;
    storage.items.remove(edited.title);
    edited.title = 'My modified routine';
    edited.notes = 'Personal notes';
    edited.sets.first.exercises.first.duration = 45;
    await storage.save(edited);
    await library.applySelection(
        definitions, {for (final d in definitions) d.id: false});
    expect(
        (await storage.read()).where(DefaultWorkoutLibrary.isVisible), isEmpty);
    final reopened = DefaultWorkoutLibrary(
        preferences: await SharedPreferences.getInstance(),
        read: storage.read,
        save: storage.save);
    expect(reopened.setupComplete, isTrue);
    await reopened
        .applySelection(definitions, {for (final d in definitions) d.id: true});
    final restored = (await storage.read())
        .firstWhere((w) => w.defaultWorkoutId == edited.defaultWorkoutId);
    expect(restored.title, 'My modified routine');
    expect(restored.notes, 'Personal notes');
    expect(restored.sets.first.exercises.first.duration, 45);
    expect(restored.sets.first.exercises.first.id,
        edited.sets.first.exercises.first.id);
    expect(storage.items.length, 4);
  });

  test(
      'Existing personal workouts do not trigger onboarding or get overwritten by defaults',
      () async {
    final personal = Workout(
        title: definitions.first.createWorkout().title, notes: 'Keep me');
    await storage.save(personal);
    expect(library.shouldOfferSetup(await storage.read()), isFalse);
    await library.applySelection(definitions, {});
    expect(storage.items[personal.title]!.notes, 'Keep me');
    expect(storage.items[personal.title]!.defaultWorkoutId, isNull);
    expect(storage.items.length, 5);
  });

  test('Retry after partial setup does not duplicate defaults', () async {
    var writes = 0;
    final failing = DefaultWorkoutLibrary(
        preferences: await SharedPreferences.getInstance(),
        read: storage.read,
        save: (w) async {
          if (++writes == 2) throw StateError('Temporary storage failure');
          await storage.save(w);
        });
    await expectLater(
        failing.applySelection(definitions, {}), throwsStateError);
    expect(failing.setupComplete, isFalse);
    expect(failing.shouldOfferSetup(await storage.read()), isTrue);
    await library.applySelection(definitions, {});
    expect(storage.items.length, 4);
  });

  test(
      'Default movement fields are specific, with shared dosing and precautions once',
      () {
    for (final definition in definitions) {
      final workout = definition.createWorkout();
      expect('Stop exercises'.allMatches(workout.notes).length, 1);
      expect(workout.notes, isNot(contains('5–10 repetitions')));
      var progressions = 0;
      for (final e in workout.sets.expand((s) => s.exercises)) {
        if (e.name == 'Rest') {
          expect(e.details.values.every((v) => v == null), isTrue);
          continue;
        }
        for (final field in ['setup', 'steps', 'formCues', 'commonMistakes']) {
          expect(e.details[field]?.trim(), isNotEmpty,
              reason: '${e.name}: $field');
        }
        for (final value in e.details.values.whereType<String>()) {
          expect(value, isNot(contains('clinician clearance')));
          expect(value, isNot(contains('Stop for new or increasing')));
          expect(value, isNot(contains('5–10')));
        }
        if (e.makingItHarder != null) progressions++;
      }
      expect(
          progressions,
          lessThan(workout.sets
              .expand((s) => s.exercises)
              .where((e) => e.name != 'Rest')
              .length));
    }
  });

  test(
      'One-time enrichment updates old defaults while preserving customized movement text and settings',
      () async {
    final definition = definitions.first;
    final old = definition.createWorkout()..notes = definition.previousNotes!;
    for (final e in old.sets.expand((s) => s.exercises)) {
      if (e.name == 'Rest') continue;
      final previous =
          definition.previousDetails[e.name] as Map<String, dynamic>;
      for (final field in Exercise.detailLabels.keys) {
        e.setDetail(field, previous[field] as String? ?? '');
      }
    }
    old.defaultEnabled = false;
    old.sets.first.repetitions = 3;
    old.sets.first.exercises.first.duration = 47;
    final customized = old.sets.first.exercises[2];
    customized.steps = 'A personally prescribed movement';
    final customCue = old.sets.first.exercises[4];
    customCue.formCues = 'Keep my therapist’s cue';
    await storage.save(old);
    await storage.save(Workout(title: 'Personal', notes: 'Leave alone'));
    expect(
        await library.upgradeStoredInstructions(await storage.read()), isTrue);
    final updated = (await storage.read())
        .firstWhere((w) => w.defaultWorkoutId == definition.id);
    expect(updated.sets.first.exercises.first.formCues, isNotEmpty);
    expect(updated.sets.first.exercises.first.duration, 47);
    expect(updated.sets.first.repetitions, 3);
    expect(updated.defaultEnabled, isFalse);
    expect(updated.sets.first.exercises[2].steps,
        'A personally prescribed movement');
    expect(updated.sets.first.exercises[2].formCues, isNull);
    expect(updated.sets.first.exercises[4].formCues, 'Keep my therapist’s cue');
    expect(updated.notes, definition.createWorkout().notes);
    expect(storage.items['Personal']!.notes, 'Leave alone');
    updated.sets.first.exercises.first.formCues = null;
    await storage.save(updated);
    expect(
        await library.upgradeStoredInstructions(await storage.read()), isFalse);
    expect(
        (await storage.read())
            .firstWhere((w) => w.defaultWorkoutId == definition.id)
            .sets
            .first
            .exercises
            .first
            .formCues,
        isNull);
  });

  test('Imported default backups become independent visible copies', () {
    final original = definitions.first.createWorkout()..defaultEnabled = false;
    final imported = parseWorkoutImport(jsonEncode(original.toJson())).single;
    expect(imported.defaultWorkoutId, isNull);
    expect(imported.defaultEnabled, isTrue);
    expect(imported.routineGuidance, original.routineGuidance);
    expect(DefaultWorkoutLibrary.isVisible(imported), isTrue);
  });
}
