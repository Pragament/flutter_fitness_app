import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:just_another_workout_timer/widgets/workout_notes.dart';

void main() {
  testWidgets('Shared workout notes are collapsed by default and expand once',
      (tester) async {
    await tester.pumpWidget(const MaterialApp(
        home: Scaffold(
            body:
                WorkoutNotes(notes: 'Shared guidance\nAnother shared note'))));
    expect(find.text('Workout notes'), findsOneWidget);
    expect(find.text('Shared guidance\nAnother shared note'), findsNothing);
    await tester.tap(find.text('Workout notes'));
    await tester.pumpAndSettle();
    expect(find.text('Shared guidance\nAnother shared note'), findsOneWidget);
    await tester.pumpWidget(
        const MaterialApp(home: Scaffold(body: WorkoutNotes(notes: ''))));
    expect(find.text('Workout notes'), findsNothing);
  });
}
