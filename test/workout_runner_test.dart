import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:prefs/prefs.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:just_another_workout_timer/generated/l10n.dart';
import 'package:just_another_workout_timer/layouts/workout_runner.dart';
import 'package:just_another_workout_timer/utils/timetable.dart';
import 'package:just_another_workout_timer/utils/tts_helper.dart';
import 'package:just_another_workout_timer/utils/sound_helper.dart';
import 'package:just_another_workout_timer/utils/workout.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await Prefs.init();
    await Prefs.setBool('wakelock', false);
    await Prefs.setBool('ticks', false);
    await Prefs.setBool('halftime', false);
    await Prefs.setString('sound', 'none');
    TTSHelper.available = false;
    TTSHelper.useTTS = false;
    SoundHelper.useSound = false;
  });

  for (final expanded in [false, true]) {
    testWidgets(
        'GIF → rest → GIF and rotation preserve playback (expanded=$expanded)',
        (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(360, 780);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await Prefs.setBool('expanded_setlist', expanded);
      final workout = Workout(sets: [
        Set(exercises: [
          Exercise(
              name: 'Long exercise name for layout',
              duration: 4,
              gifId: 'glute-bridge',
              setup: 'Lie down'),
          Exercise(name: 'Rest', duration: 4),
          Exercise(
              name: 'Clamshell',
              duration: 4,
              gifId: 'clamshell',
              steps: 'Move slowly'),
        ]),
        Set(exercises: [Exercise(name: 'Rest', duration: 4)]),
      ]);
      await tester.pumpWidget(MaterialApp(
        localizationsDelegates: const [S.delegate],
        home: WorkoutPage(workout: workout),
      ));
      await tester.pump();
      final element = tester.element(find.byType(WorkoutPageContent));
      final timetable = Provider.of<Timetable>(element, listen: false);
      expect(timetable.isInitialized, isTrue);
      timetable.timerStart();
      await tester.pump(const Duration(seconds: 10));
      expect(timetable.currentExercise.gifId, 'glute-bridge');
      expect(tester.takeException(), isNull);
      await tester.pump(const Duration(seconds: 4));
      expect(timetable.currentExercise.name, 'Rest');
      expect(timetable.currentExercise.gifId, isNull);
      expect(tester.takeException(), isNull);
      tester.view.physicalSize = const Size(780, 360);
      await tester.pump();
      expect(timetable.isActive, isTrue);
      expect(timetable.currentSecond, 14);
      expect(tester.takeException(), isNull);
      await tester.pump(const Duration(seconds: 4));
      expect(timetable.currentExercise.gifId, 'clamshell');
      expect(tester.takeException(), isNull);
      tester.view.physicalSize = const Size(360, 780);
      await tester.pump();
      expect(timetable.currentSecond, 18);
      expect(timetable.isActive, isTrue);
      expect(tester.takeException(), isNull);
      await tester.pump(const Duration(seconds: 4));
      expect(timetable.currentSet, workout.sets[1]);
      expect(tester.takeException(), isNull);
      timetable.timerStop();
      timetable.resetWorkout();
      await tester.pump();
      expect(timetable.currentSecond, 0);
      expect(timetable.currentExercise, workout.sets[0].exercises[0]);
      expect(timetable.currentReps, 0);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 1));
      expect(tester.takeException(), isNull);
    });
  }
}
