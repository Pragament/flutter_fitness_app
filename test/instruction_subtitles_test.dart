import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:just_another_workout_timer/widgets/instruction_subtitles.dart';
import 'package:just_another_workout_timer/utils/tts_helper.dart';
import 'package:just_another_workout_timer/widgets/pdf_export_options.dart';

void main() {
  testWidgets(
      'Subtitles follow the spoken field and disappear on stop or another exercise',
      (tester) async {
    TTSHelper.instructionOwner.value = 'current';
    TTSHelper.instructionSubtitle.value = null;
    await tester.pumpWidget(const MaterialApp(
        home: Scaffold(body: InstructionSubtitles(exerciseId: 'current'))));
    expect(find.byKey(const ValueKey('instruction-subtitles')), findsNothing);
    for (final field in [
      'Setup',
      'Steps',
      'Form cues',
      'Common mistakes',
      'Sets and reps',
      'Making it harder'
    ]) {
      TTSHelper.instructionSubtitle.value =
          InstructionSubtitle(field, 'Spoken $field text');
      await tester.pump();
      expect(find.text(field), findsOneWidget);
      expect(find.text('Spoken $field text'), findsOneWidget);
    }
    TTSHelper.instructionOwner.value = 'other';
    TTSHelper.instructionSubtitle.value =
        const InstructionSubtitle('Setup', 'Other exercise');
    await tester.pump();
    expect(find.byKey(const ValueKey('instruction-subtitles')), findsNothing);
    TTSHelper.instructionOwner.value = null;
    TTSHelper.instructionSubtitle.value = null;
    await tester.pump();
    expect(tester.takeException(), isNull);
  });
  testWidgets('PDF download offers one, two and three columns', (tester) async {
    int? result;
    await tester.pumpWidget(MaterialApp(
        home: Builder(
            builder: (context) => Scaffold(
                    body: TextButton(
                  onPressed: () async {
                    result = await showPdfExportOptions(context);
                  },
                  child: const Text('Export'),
                )))));
    await tester.tap(find.text('Export'));
    await tester.pumpAndSettle();
    expect(find.text('1 column - larger text'), findsOneWidget);
    expect(find.text('2 columns - compact'), findsOneWidget);
    await tester.tap(find.text('3 columns - most compact'));
    await tester.pumpAndSettle();
    expect(result, 3);
  });
}
