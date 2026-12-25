import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prefs/prefs.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:just_another_workout_timer/generated/l10n.dart';
import 'package:just_another_workout_timer/utils/exercise_gif_catalog.dart';
import 'package:just_another_workout_timer/utils/timetable.dart';
import 'package:just_another_workout_timer/utils/tts_helper.dart';
import 'package:just_another_workout_timer/utils/sound_helper.dart';
import 'package:just_another_workout_timer/utils/workout.dart';
import 'package:just_another_workout_timer/utils/workout_import.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await Prefs.init();
    await Prefs.setString('sound', 'none');
    await Prefs.setBool('halftime', false);
    await Prefs.setBool('ticks', false);
    TTSHelper.available = false;
    TTSHelper.useTTS = false;
    SoundHelper.useSound = false;
  });

  test('Multiple IDs round-trip; legacy IDs merge without extra random weight',
      () {
    final e = Exercise(
        gifId: 'glute-bridge',
        gifIds: ['glute-bridge', 'glute-bridge-cdc', 'glute-bridge-cdc']);
    expect(e.availableGifIds, ['glute-bridge', 'glute-bridge-cdc']);
    final imported = parseWorkoutImport(jsonEncode(Workout(sets: [
      Set(exercises: [e])
    ]).toJson()))
        .single
        .sets
        .single
        .exercises
        .single;
    expect(imported.availableGifIds, e.availableGifIds);
    expect(imported.hasDetails, isTrue);
    expect(
        Exercise.fromJson(
                {'name': 'Legacy', 'duration': 30, 'gifId': 'glute-bridge'})
            .availableGifIds,
        ['glute-bridge']);
    for (final bad in [
      42,
      'glute-bridge',
      [4],
      ['../x.gif'],
      [''],
      [null]
    ]) {
      final value = Workout().toJson();
      (value['sets'][0]['exercises'][0] as Map<String, dynamic>)['gifIds'] =
          bad;
      expect(
          () => parseWorkoutImport(jsonEncode(value)), throwsFormatException);
    }
  });

  test('Random selection uses both variants and skips unknown or duplicate IDs',
      () async {
    final ids = [
      'unknown-exercise',
      'glute-bridge',
      'glute-bridge-cdc',
      'glute-bridge'
    ];
    final available = await ExerciseGifCatalog.availableEntries(ids);
    expect(available.map((e) => e.id).toList(),
        ['glute-bridge', 'glute-bridge-cdc']);
    final random = Random(7);
    final selected = <String>{};
    for (var i = 0; i < 30; i++) {
      selected
          .add((await ExerciseGifCatalog.pickRandom(ids, random: random))!.id);
    }
    expect(selected, {'glute-bridge', 'glute-bridge-cdc'});
    expect(await ExerciseGifCatalog.pickRandom(['unknown-exercise']), isNull);
    expect(await ExerciseGifCatalog.pickRandom([]), isNull);
  });

  testWidgets(
      'A GIF stays stable during ticks, pause and orientation; exercise visits choose again',
      (tester) async {
    late BuildContext context;
    await tester.pumpWidget(MaterialApp(
        localizationsDelegates: const [S.delegate],
        home: Builder(builder: (c) {
          context = c;
          return const SizedBox();
        })));
    await tester.pumpAndSettle();
    var choices = 0;
    final timetable = Timetable(
        context,
        Workout(sets: [
          Set(repetitions: 2, exercises: [
            Exercise(
                name: 'Bridge',
                duration: 3,
                gifIds: ['glute-bridge', 'glute-bridge-cdc']),
            Exercise(name: 'Rest', duration: 2),
          ])
        ]), gifPicker: (ids) async {
      final list = ids.toList();
      return list.isEmpty
          ? null
          : ExerciseGifEntry({'id': list[(choices++) % list.length]});
    });
    timetable.buildTimetable();
    await tester.pump();
    timetable.timerStart();
    await tester.pump(const Duration(seconds: 10));
    final id = timetable.currentGifId;
    final count = choices;
    expect(id, isNotNull);
    await tester.pump(const Duration(seconds: 1));
    expect(timetable.currentGifId, id);
    expect(choices, count);
    tester.view.physicalSize = const Size(900, 400);
    addTearDown(tester.view.resetPhysicalSize);
    await tester.pump();
    timetable.timerStop();
    await tester.pump();
    expect(timetable.currentGifId, id);
    expect(choices, count);
    timetable.timerStart();
    await tester.pump(const Duration(seconds: 2));
    expect(timetable.currentExercise.name, 'Rest');
    expect(timetable.currentGifId, isNull);
    await tester.pump(const Duration(seconds: 2));
    expect(timetable.currentExercise.name, 'Bridge');
    expect(choices, count + 1);
    expect(timetable.currentGifId, isNot(id));
    timetable.dispose();
  });

  testWidgets(
      'Late selections from a prior visit cannot replace the current GIF',
      (tester) async {
    late BuildContext context;
    await tester.pumpWidget(MaterialApp(
        localizationsDelegates: const [S.delegate],
        home: Builder(builder: (c) {
          context = c;
          return const SizedBox();
        })));
    await tester.pumpAndSettle();
    final pending = <Completer<ExerciseGifEntry?>>[];
    final timetable = Timetable(
        context,
        Workout(sets: [
          Set(exercises: [
            Exercise(gifIds: ['glute-bridge', 'glute-bridge-cdc'])
          ])
        ]), gifPicker: (ids) {
      final value = Completer<ExerciseGifEntry?>();
      pending.add(value);
      return value.future;
    });
    timetable.buildTimetable();
    timetable.resetWorkout();
    pending.first.complete(ExerciseGifEntry({'id': 'glute-bridge'}));
    await tester.pump();
    expect(timetable.currentGifId, isNull);
    pending.last.complete(ExerciseGifEntry({'id': 'glute-bridge-cdc'}));
    await tester.pump();
    expect(timetable.currentGifId, 'glute-bridge-cdc');
    timetable.dispose();
  });
}
