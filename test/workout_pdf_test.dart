import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/services.dart';
import 'package:just_another_workout_timer/utils/workout.dart';
import 'package:just_another_workout_timer/utils/workout_import.dart';
import 'package:just_another_workout_timer/utils/workout_pdf.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test(
      'Full PDF handles optional fields, Unicode, GIF previews and long instructions',
      () async {
    final temp =
        await Directory.systemTemp.createTemp('workout-pdf-regression-');
    addTearDown(() => temp.delete(recursive: true));
    final workout = Workout(
        title: 'Full workout - Français Русский',
        notes: 'Shared workout guidance belongs here once.',
        routineGuidance:
            '5–10 reps • 1–2 sets • 3–5-second muscle-contraction holds',
        sets: [
          Set(repetitions: 2, exercises: [
            Exercise(
                name: 'Glute bridge',
                duration: 30,
                gifIds: ['glute-bridge', 'glute-bridge-cdc'],
                setup: 'Setup text',
                steps: 'Step text. ' * 600,
                formCues: 'Form cues text',
                commonMistakes: 'Common mistakes text',
                setsAndReps: 'Sets and reps text',
                makingItHarder: 'Making it harder text'),
            Exercise(name: 'Rest', duration: 60),
          ]),
        ]);
    for (final columns in [1, 2, 3]) {
      final bytes = await buildWorkoutPdf(workout, columns: columns);
      expect(ascii.decode(bytes.take(4).toList()), '%PDF');
      expect(bytes.length, greaterThan(1000));
      await File('${temp.path}/workout-pdf-regression-${columns}col.pdf')
          .writeAsBytes(bytes);
    }
    final data = await rootBundle.load('assets/exercise_gifs/glute-bridge.gif');
    final frames = workoutGifFrames(data.buffer.asUint8List());
    expect(frames.length, 2);
    expect(frames.first, isNot(orderedEquals(frames.last)));
  });
  final input = Platform.environment['WORKOUT_PDF_INPUT'];
  final output = Platform.environment['WORKOUT_PDF_OUTPUT'];
  if (input != null && output != null) {
    test('Export supplied workout without altering instructions', () async {
      final workout =
          parseWorkoutImport(await File(input).readAsString()).single;
      for (final columns in [1, 2, 3]) {
        final bytes = await buildWorkoutPdf(workout, columns: columns);
        await File(output.replaceFirst('.pdf', '-${columns}col.pdf'))
            .writeAsBytes(bytes);
        expect(bytes.length, greaterThan(1000));
      }
    });
  }
}
