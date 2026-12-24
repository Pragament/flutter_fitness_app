import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prefs/prefs.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:just_another_workout_timer/utils/workout.dart';
import 'package:just_another_workout_timer/utils/tts_helper.dart';
import 'package:just_another_workout_timer/widgets/automatic_instruction_settings.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await Prefs.init();
    for (final field in Exercise.detailLabels.keys) {
      await Prefs.setBool('tts_auto_$field', false);
    }
  });
  testWidgets(
      'Multi-select saves selection, cancel preserves it, and clear all disables it',
      (tester) async {
    await tester.pumpWidget(const MaterialApp(
        home: Scaffold(body: AutomaticInstructionSettings())));
    await tester.tap(find.text('Automatic instruction playback'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Select all'));
    await tester.pump();
    await tester.tap(find.text('Steps'));
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(TTSHelper.automaticInstructionFields.length, 5);
    expect(TTSHelper.automaticInstructionFields, isNot(contains('steps')));
    await tester.tap(find.text('Automatic instruction playback'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Clear all'));
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(TTSHelper.automaticInstructionFields.length, 5);
    await tester.tap(find.text('Automatic instruction playback'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Clear all'));
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(TTSHelper.automaticInstructionFields, isEmpty);
    expect(find.textContaining('Off •'), findsOneWidget);
  });
}
