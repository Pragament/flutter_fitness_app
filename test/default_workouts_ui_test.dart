import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:just_another_workout_timer/generated/l10n.dart';
import 'package:just_another_workout_timer/layouts/default_workouts_page.dart';
import 'package:just_another_workout_timer/layouts/home_page.dart';
import 'package:just_another_workout_timer/utils/default_workouts.dart';
import 'package:just_another_workout_timer/utils/workout.dart';
import 'package:just_another_workout_timer/widgets/workout_guidance.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Map<String, Workout> stored;
  late DefaultWorkoutLibrary library;
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await DefaultWorkoutCatalog.load();
    stored = {};
    library = DefaultWorkoutLibrary(
        preferences: await SharedPreferences.getInstance(),
        read: () async =>
            stored.values.map((w) => Workout.fromJson(w.toJson())).toList(),
        save: (w) async {
          stored[w.title] = Workout.fromJson(w.toJson());
        });
  });
  Widget app() => MaterialApp(
      debugShowCheckedModeBanner: false,
      localizationsDelegates: const [S.delegate],
      home: HomePage(library: library));

  testWidgets(
      'Fresh install offers checked defaults, allows disabling all and remembers the choice',
      (tester) async {
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();
    expect(find.text('Choose default workouts'), findsOneWidget);
    expect(find.byType(DefaultWorkoutsPage), findsOneWidget);
    final first =
        tester.widget<CheckboxListTile>(find.byType(CheckboxListTile).first);
    expect(first.value, isTrue);
    expect(find.textContaining('5–10 reps per exercise'), findsOneWidget);
    await tester.tap(find.text('Disable all'));
    await tester.pump();
    expect(
        tester
            .widget<CheckboxListTile>(find.byType(CheckboxListTile).first)
            .value,
        isFalse);
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    expect(find.byType(DefaultWorkoutsPage), findsNothing);
    expect(find.text('No workouts enabled yet.'), findsOneWidget);
    expect(stored.length, 4);
    expect(stored.values.every((w) => !w.defaultEnabled), isTrue);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();
    expect(find.byType(DefaultWorkoutsPage), findsNothing);
    await tester.tap(find.byTooltip('Default workouts'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Enable all'));
    await tester.tap(find.text('Save selection'));
    await tester.pumpAndSettle();
    expect(stored.values.every((w) => w.defaultEnabled), isTrue);
    expect(find.text('L4–L5 physio – complete'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'Upgrades leave personal workouts alone; cancelling the manager does not seed defaults',
      (tester) async {
    stored['My plan'] = Workout(title: 'My plan');
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();
    expect(find.byType(DefaultWorkoutsPage), findsNothing);
    expect(find.text('My plan'), findsOneWidget);
    await tester.tap(find.byTooltip('Default workouts'));
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(stored.length, 1);
    expect(find.text('My plan'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'Workout guidance is visible without expanding details and can be omitted',
      (tester) async {
    final workout = (await DefaultWorkoutCatalog.load()).first.createWorkout();
    await tester.pumpWidget(
        MaterialApp(home: Scaffold(body: WorkoutGuidance(workout: workout))));
    expect(find.textContaining('5–10 reps per exercise'), findsOneWidget);
    expect(find.textContaining('3–5 seconds'), findsOneWidget);
    await tester.pumpWidget(
        MaterialApp(home: Scaffold(body: WorkoutGuidance(workout: Workout()))));
    expect(find.text('Reps and holds guidance'), findsNothing);
  });
}
