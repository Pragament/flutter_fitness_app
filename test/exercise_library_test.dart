import 'dart:convert';
import 'package:flutter/material.dart' hide Set;
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:just_another_workout_timer/utils/exercise_library.dart';
import 'package:just_another_workout_timer/utils/workout.dart';
import 'package:just_another_workout_timer/utils/workout_import.dart';
import 'package:just_another_workout_timer/layouts/exercise_library_page.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test(
      'Library round trip preserves URLs, categories, instructions and variants',
      () async {
    final exercise = Exercise(
        name: 'Seated ankle pumps',
        category: 'Seated',
        imageUrl: 'https://example.com/pump.jpg',
        duration: 42,
        steps: 'Move the ankle.',
        gifIds: ['ankle-pump']);
    final text = exportExerciseLibrary([exercise], notes: 'Shared notes');
    final restored = parseExerciseLibrary(text).single;
    expect(restored.imageUrl, exercise.imageUrl);
    expect(restored.category, 'Seated');
    expect(restored.steps, exercise.steps);
    expect(restored.gifIds, ['ankle-pump']);
    expect(restored.duration, 42);
    expect(jsonDecode(text)['notes'], 'Shared notes');
    final workout = parseWorkoutImport(jsonEncode({
      'workouts': [
        Workout(sets: [
          Set(exercises: [restored])
        ]).toJson()
      ]
    })).single;
    expect(workout.sets.single.exercises.single.imageUrl, exercise.imageUrl);
    for (final bad in [
      'file:///tmp/x.jpg',
      'data:image/png;base64,abc',
      'javascript:alert(1)',
      'http://example.com/x.jpg',
      'https://name:secret@example.com/x.jpg',
      'https:///x.jpg'
    ]) {
      final data = jsonDecode(text);
      data['exercises'][0]['imageUrl'] = bad;
      expect(
          () => parseExerciseLibrary(jsonEncode(data)), throwsFormatException,
          reason: bad);
    }
    expect(() => parseExerciseLibrary('{}'), throwsFormatException);
    SharedPreferences.setMockInitialValues({});
    final store = ExerciseLibraryStore(await SharedPreferences.getInstance());
    expect(await store.merge([restored], notes: 'Shared notes'), 1);
    expect(await store.merge([restored], notes: 'Shared notes'), 0);
    expect(store.read().single.imageUrl, exercise.imageUrl);
    expect(store.notes, 'Shared notes');
  });
  test(
      'Library merges default/custom workouts, skips rests and keeps distinct variants',
      () {
    final e = Exercise(
        name: 'Ankle pumps', setup: 'Sit in a chair.', category: 'Seated');
    final workouts = [
      Workout(title: 'Default', notes: 'One shared note', sets: [
        Set(exercises: [e, Exercise(name: 'Rest')])
      ]),
      Workout(title: 'Custom', sets: [
        Set(exercises: [Exercise.fromJson(e.toJson())])
      ])
    ];
    final rows = collectLibraryExercises(
        workouts, [Exercise(name: 'Ankle pumps', category: 'Supine')]);
    expect(rows.length, 2);
    expect(rows.firstWhere((r) => r.category == 'Seated').sources,
        {'Default', 'Custom'});
    expect(rows.firstWhere((r) => r.category == 'Seated').notes,
        {'One shared note'});
    expect(
        exerciseCategory(Exercise(name: 'Example', setup: 'Lie on your back.')),
        'Supine');
    expect(exerciseCategory(Exercise(name: 'Example', category: 'seated')),
        'Seated');
  });
  test('Export/import and legacy media keep duplicate identity stable', () {
    final original = Exercise(
        name: 'Seated movement',
        setup: 'Sit on a chair.',
        gifId: 'glute-bridge',
        gifIds: ['glute-bridge-cdc']);
    final imported =
        parseExerciseLibrary(exportExerciseLibrary([original])).single;
    expect(libraryExerciseKey(original), libraryExerciseKey(imported));
    imported.gifId = null;
    imported.gifIds = ['glute-bridge-cdc', 'glute-bridge'];
    expect(libraryExerciseKey(original), libraryExerciseKey(imported));
    expect(
        collectLibraryExercises([
          Workout(sets: [
            Set(exercises: [original])
          ])
        ], [
          imported
        ]).length,
        1);
  });
  test('Quick workout retains selection order and uses independent IDs', () {
    final a = Exercise(name: 'First', duration: 20),
        b = Exercise(name: 'Second', duration: 40);
    final w = quickWorkout([b, a], restSeconds: 5);
    expect(w.sets.single.exercises.map((e) => e.name),
        ['Second', 'Rest', 'First', 'Rest']);
    expect(w.duration, 70);
    expect(w.sets.single.exercises.first.id, isNot(b.id));
    w.sets.single.exercises.first.name = 'Changed';
    expect(b.name, 'Second');
    expect(quickWorkout([a], restSeconds: 0).sets.single.exercises.length, 1);
    expect(() => quickWorkout([]), throwsFormatException);
  });
  testWidgets(
      'Category filtering keeps numbered selection order through creation',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    final a =
        LibraryExercise(Exercise(name: 'Alpha', category: 'Seated'), 'Default');
    final b =
        LibraryExercise(Exercise(name: 'Beta', category: 'Standing'), 'Custom');
    Workout? created;
    await tester.pumpWidget(MaterialApp(
        home: ExerciseLibraryPage(
            loader: () async => [a, b], onCreate: (w) => created = w)));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Beta'));
    await tester.pump();
    await tester.tap(find.widgetWithText(ChoiceChip, 'Seated'));
    await tester.pump();
    expect(find.text('Beta'), findsNothing);
    await tester.tap(find.text('Alpha'));
    await tester.pump();
    expect(find.widgetWithText(CircleAvatar, '2'), findsOneWidget);
    await tester.tap(find.widgetWithText(ChoiceChip, 'All'));
    await tester.pump();
    expect(find.widgetWithText(CircleAvatar, '1'), findsOneWidget);
    await tester.tap(find.text('Create workout (2)'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Review workout'));
    await tester.pumpAndSettle();
    expect(created!.sets.single.exercises.map((e) => e.name),
        ['Beta', 'Rest', 'Alpha', 'Rest']);
    await tester.pump(const Duration(seconds: 1));
  });
  testWidgets(
      'Library import previews before merging; export preserves selected order',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    final store = ExerciseLibraryStore(await SharedPreferences.getInstance());
    final incoming = exportExerciseLibrary([
      Exercise(name: 'Alpha', category: 'Seated'),
      Exercise(name: 'Beta', category: 'Standing')
    ]);
    String? exported;
    await tester.pumpWidget(MaterialApp(
        home: ExerciseLibraryPage(
            store: store,
            loader: () async => collectLibraryExercises([], store.read()),
            readFile: () async => incoming,
            exportFile: (name, text) async {
              exported = text;
            })));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Import exercise library'));
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.text('Import 2 exercises?'), findsOneWidget);
    expect(store.read(), isEmpty);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(store.read(), isEmpty);
    await tester.tap(find.byTooltip('Import exercise library'));
    await tester.pump(const Duration(milliseconds: 350));
    await tester.tap(find.text('Import library'));
    await tester.pumpAndSettle();
    expect(store.read().length, 2);
    await tester.tap(find.text('Beta'));
    await tester.pump();
    await tester.tap(find.text('Alpha'));
    await tester.pump();
    await tester.tap(find.byType(PopupMenuButton<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Export selected exercises'));
    await tester.pumpAndSettle();
    expect(
        parseExerciseLibrary(exported!).map((e) => e.name), ['Beta', 'Alpha']);
    await tester.pump(const Duration(seconds: 5));
  });
}
