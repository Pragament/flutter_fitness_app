import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:just_another_workout_timer/utils/workout.dart';
import 'package:just_another_workout_timer/widgets/exercise_details.dart';

void main() {
  testWidgets('Details default collapsed; global controls and individual toggles preserve edits', (tester) async {
    final controller = DetailsExpansionController();
    final first = Exercise(name: 'First', setup: 'Starting position');
    final second = Exercise(name: 'Second');
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: SingleChildScrollView(child: Column(children: [
      DetailsExpansionButtons(controller: controller),
      ExerciseDetails(exercise: first, controller: controller, onChanged: () {}),
      ExerciseDetails(exercise: second, controller: controller, onChanged: () {}),
    ])))));
    expect(find.byType(TextFormField), findsNothing);
    await tester.tap(find.text('Expand all'));
    await tester.pump();
    expect(find.byType(TextFormField), findsNWidgets(12));
    await tester.enterText(find.byType(TextFormField).first, 'Updated setup');
    expect(first.setup, 'Updated setup');
    await tester.tap(find.text('Collapse all'));
    await tester.pump();
    expect(find.byType(TextFormField), findsNothing);
    await tester.tap(find.text('Exercise details (optional)').first);
    await tester.pump();
    expect(find.byType(TextFormField), findsNWidgets(6));
    expect(find.text('Updated setup'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    controller.dispose();
  });

  testWidgets('Read-only details omit empty fields and survive parent rebuilds', (tester) async {
    final controller = DetailsExpansionController();
    final exercise = Exercise(setup: 'Starting position', steps: 'Move slowly');
    Widget page() => MaterialApp(home: Scaffold(body: ExerciseDetails(exercise: exercise, controller: controller)));
    await tester.pumpWidget(page());
    expect(find.text('Starting position'), findsNothing);
    controller.expandAll();
    await tester.pump();
    expect(find.text('Starting position'), findsOneWidget);
    expect(find.text('Form cues'), findsNothing);
    await tester.pumpWidget(page());
    expect(find.text('Move slowly'), findsOneWidget);
    controller.collapseAll();
    await tester.pump();
    expect(find.text('Move slowly'), findsNothing);
    await tester.pumpWidget(const SizedBox());
    controller.dispose();
  });
}
