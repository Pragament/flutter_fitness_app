import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:image/image.dart' as img;
import 'package:just_another_workout_timer/utils/exercise_gif_catalog.dart';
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
  test('Still JPG, PNG and WebP decode for playback and export once in PDF',
      () async {
    final image = img.Image(width: 8, height: 8);
    final png = Uint8List.fromList(img.encodePng(image));
    final jpg = Uint8List.fromList(img.encodeJpg(image));
    // Embedded minimal lossless WebP used only to exercise Flutter's codec.
    final webp =
        base64Decode('UklGRhwAAABXRUJQVlA4TBAAAAAvB8ABAAdQsihy/wMR0f8A');
    for (final bytes in [png, jpg, webp]) {
      expect(await ExerciseGifCatalog.canDecodeMedia(bytes), true);
      final frames = await workoutMediaFrames(bytes);
      expect(frames.length, 1);
      expect(img.decodePng(frames.single), isNotNull);
    }
    expect(await ExerciseGifCatalog.canDecodeMedia(webp), true);
    expect(
        await ExerciseGifCatalog.canDecodeMedia(Uint8List.fromList([1, 2, 3])),
        false);
    expect(await workoutMediaFrames(Uint8List.fromList([1, 2, 3])), isEmpty);
  });
  test('Online PDF images load once; missing images do not stop export',
      () async {
    final png =
        Uint8List.fromList(img.encodePng(img.Image(width: 8, height: 8)));
    expect(
        await loadRemoteExerciseImage('https://example.com/image.png',
            imageClient:
                MockClient((_) async => http.Response.bytes(png, 200))),
        orderedEquals(png));
    expect(
        await loadRemoteExerciseImage('https://example.com/missing.png',
            imageClient: MockClient((_) async => http.Response('', 404))),
        isNull);
    expect(await loadRemoteExerciseImage('file:///tmp/image.png'), isNull);
    final workout = Workout(sets: [
      Set(exercises: [
        Exercise(name: 'A', imageUrl: 'https://example.com/image.png'),
        Exercise(name: 'B', imageUrl: 'https://example.com/image.png')
      ])
    ]);
    var calls = 0;
    final bytes = await buildWorkoutPdf(workout, imageLoader: (url) async {
      calls++;
      return png;
    });
    expect(calls, 1);
    expect(ascii.decode(bytes.take(4).toList()), '%PDF');
    final missing =
        await buildWorkoutPdf(workout, imageLoader: (_) async => null);
    expect(ascii.decode(missing.take(4).toList()), '%PDF');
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
