import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:just_another_workout_timer/utils/exercise_gif_catalog.dart';
import 'package:just_another_workout_timer/utils/tts_helper.dart';
import 'package:just_another_workout_timer/utils/workout.dart';
import 'package:just_another_workout_timer/widgets/exercise_details.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() async {
    await ExerciseGifCatalog.load();
    TTSHelper.available = false;
    TTSHelper.useTTS = false;
  });
  testWidgets(
      'Editor selects multiple variants, cancels without changes and clears all',
      (tester) async {
    final exercise = Exercise(gifId: 'glute-bridge');
    final controller = DetailsExpansionController()..expanded = true;
    var changed = 0;
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: SingleChildScrollView(
                child: ExerciseDetails(
                    exercise: exercise,
                    controller: controller,
                    onChanged: () => changed++)))));
    Future<void> settleIo() async {
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 50)));
      await tester.pump(const Duration(milliseconds: 300));
    }

    await settleIo();
    await tester.tap(find.byKey(ValueKey('choose-gifs-${exercise.id}')));
    await tester.pump(const Duration(milliseconds: 300));
    final alternative =
        find.byKey(const ValueKey('gif-choice-glute-bridge-cdc'));
    await tester.scrollUntilVisible(alternative, 200,
        scrollable: find
            .descendant(
                of: find.byType(AlertDialog), matching: find.byType(Scrollable))
            .last);
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(alternative);
    await tester.pump();
    await tester.tap(find.text('Use selection'));
    await settleIo();
    expect(exercise.availableGifIds, ['glute-bridge', 'glute-bridge-cdc']);
    expect(exercise.gifId, isNull);
    expect(changed, 1);
    await tester.tap(find.byKey(ValueKey('choose-gifs-${exercise.id}')));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text('Clear all'));
    await tester.tap(find.text('Cancel'));
    await settleIo();
    expect(exercise.availableGifIds.length, 2);
    expect(changed, 1);
    await tester.tap(find.byKey(ValueKey('choose-gifs-${exercise.id}')));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text('Clear all'));
    await tester.tap(find.text('Use selection'));
    await settleIo();
    expect(exercise.availableGifIds, isEmpty);
    expect(changed, 2);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    controller.dispose();
  });
}
