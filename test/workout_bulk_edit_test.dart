import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:just_another_workout_timer/generated/l10n.dart';
import 'package:just_another_workout_timer/layouts/workout_builder.dart';
import 'package:just_another_workout_timer/utils/workout.dart';
import 'package:just_another_workout_timer/utils/workout_bulk_edit.dart';
import 'package:just_another_workout_timer/widgets/workout_bulk_edit_dialog.dart';

Workout sample() => Workout(
        title: 'Bulk sample',
        notes: 'Keep shared notes',
        routineGuidance: 'Keep physical reps',
        sets: [
          Set(repetitions: 1, exercises: [
            Exercise(
                name: 'Bridge',
                duration: 30,
                steps: 'Keep steps',
                setsAndReps: 'Keep reps',
                gifIds: ['glute-bridge', 'glute-bridge-cdc']),
            Exercise(name: 'Rest', duration: 5)
          ]),
          Set(repetitions: 3, exercises: [
            Exercise(name: 'Ankle pumps', duration: 20),
            Exercise(name: ' Rest ', duration: 10)
          ]),
        ]);

void main() {
  test(
      'Bulk edit updates active durations and every set repeat count without changing content',
      () {
    final workout = sample();
    final original = Workout.fromJson(workout.toJson());
    const edit = WorkoutBulkEdit(durationSeconds: 45, setRepetitions: 2);
    expect(edit.affectedExercises(workout), 2);
    expect(edit.previewDuration(workout), 210);
    final changes = edit.apply(workout);
    expect(changes.exercises, 2);
    expect(changes.sets, 2);
    expect(workout.sets.map((s) => s.repetitions).toList(), [2, 2]);
    expect(
        workout.sets
            .map((s) => s.exercises.map((e) => e.duration).toList())
            .toList(),
        [
          [45, 5],
          [45, 10]
        ]);
    expect(workout.duration, 210);
    expect(workout.notes, original.notes);
    expect(workout.routineGuidance, original.routineGuidance);
    final e = workout.sets.first.exercises.first;
    expect(e.steps, 'Keep steps');
    expect(e.setsAndReps, 'Keep reps');
    expect(e.availableGifIds, ['glute-bridge', 'glute-bridge-cdc']);
    expect(e.id, original.sets.first.exercises.first.id);
  });
  test('Rest inclusion and partial edits are explicit', () {
    final workout = sample();
    const WorkoutBulkEdit(durationSeconds: 7, includeRest: true).apply(workout);
    expect(
        workout.sets.expand((s) => s.exercises).every((e) => e.duration == 7),
        isTrue);
    expect(workout.sets.map((s) => s.repetitions).toList(), [1, 3]);
    const WorkoutBulkEdit(setRepetitions: 4).apply(workout);
    expect(
        workout.sets.expand((s) => s.exercises).every((e) => e.duration == 7),
        isTrue);
    expect(workout.sets.every((s) => s.repetitions == 4), isTrue);
    expect(const WorkoutBulkEdit(setRepetitions: 4).apply(workout).changed,
        isFalse);
    for (final name in [
      'Rest',
      ' Pause ',
      'Riposo',
      'Dinlenme',
      'Отдых',
      'Repos'
    ]) {
      expect(WorkoutBulkEdit.isRest(Exercise(name: name)), isTrue);
    }
  });
  test('Invalid requests fail before any partial edits', () {
    final workout = sample();
    final before = jsonEncode(workout.toJson());
    for (final edit in [
      const WorkoutBulkEdit(),
      const WorkoutBulkEdit(durationSeconds: 0),
      const WorkoutBulkEdit(durationSeconds: 10801),
      const WorkoutBulkEdit(durationSeconds: 40, setRepetitions: 0),
      const WorkoutBulkEdit(setRepetitions: 100)
    ]) {
      expect(() => edit.apply(workout), throwsFormatException);
      expect(jsonEncode(workout.toJson()), before);
    }
  });
  testWidgets(
      'Dialog previews, validates and cancels without changing the workout',
      (tester) async {
    final workout = sample();
    WorkoutBulkEdit? result;
    await tester.pumpWidget(MaterialApp(
        home: Builder(
            builder: (context) => Scaffold(
                body: TextButton(
                    onPressed: () async {
                      result = await showWorkoutBulkEdit(context, workout);
                    },
                    child: const Text('Open bulk'))))));
    await tester.tap(find.text('Open bulk'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Change exercise durations'));
    await tester.pump();
    await tester.enterText(find.byKey(const ValueKey('bulk-duration')), '45');
    await tester.tap(find.text('Change repetitions for every set'));
    await tester.pump();
    await tester.enterText(find.byKey(const ValueKey('bulk-repetitions')), '2');
    await tester.pumpAndSettle();
    expect(find.textContaining('03:30'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(result, isNull);
    expect(workout.sets.first.exercises.first.duration, 30);
    expect(workout.sets.first.repetitions, 1);
    await tester.tap(find.text('Open bulk'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Change exercise durations'));
    await tester.pump();
    await tester.enterText(find.byKey(const ValueKey('bulk-duration')), '0');
    await tester.tap(find.text('Apply changes'));
    await tester.pumpAndSettle();
    expect(find.text('Enter 1–10800 seconds'), findsOneWidget);
    await tester.enterText(find.byKey(const ValueKey('bulk-duration')), '40');
    await tester.tap(find.text('Apply changes'));
    await tester.pumpAndSettle();
    expect(result!.durationSeconds, 40);
    expect(result!.includeRest, isFalse);
    expect(workout.sets.first.exercises.first.duration, 30);
  });
  testWidgets(
      'Builder applies a bulk edit and updates displayed duration values',
      (tester) async {
    final workout = sample();
    await tester.pumpWidget(MaterialApp(
        localizationsDelegates: const [S.delegate],
        home: BuilderPage(workout: workout, newWorkout: false)));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Bulk edit exercises'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Change exercise durations'));
    await tester.pump();
    await tester.enterText(find.byKey(const ValueKey('bulk-duration')), '45');
    await tester.tap(find.text('Change repetitions for every set'));
    await tester.pump();
    await tester.enterText(find.byKey(const ValueKey('bulk-repetitions')), '2');
    await tester.tap(find.text('Apply changes'));
    await tester.pumpAndSettle();
    expect(workout.sets.first.exercises.first.duration, 45);
    expect(workout.sets.last.exercises.last.duration, 10);
    expect(workout.sets.every((s) => s.repetitions == 2), isTrue);
    expect(find.text('00:45'), findsWidgets);
    expect(tester.takeException(), isNull);
  });
}
