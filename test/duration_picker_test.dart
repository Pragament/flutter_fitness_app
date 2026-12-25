import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:just_another_workout_timer/generated/l10n.dart';
import 'package:just_another_workout_timer/utils/number_stepper.dart';

void main() {
  testWidgets('Five-second rests and exact typed seconds remain accurate',
      (tester) async {
    final changes = <int>[];
    await tester.pumpWidget(MaterialApp(
        localizationsDelegates: const [S.delegate],
        home: Scaffold(
            body: NumberStepper(
                lowerLimit: 0,
                upperLimit: 120,
                value: 5,
                valueChanged: changes.add,
                formatNumber: true,
                largeSteps: true))));
    await tester.pumpAndSettle();
    expect(find.text('00:05'), findsOneWidget);
    expect(changes, isEmpty);
    await tester.tap(find.byType(NumberStepper));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '7');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(changes.last, 7);
    expect(find.text('00:07'), findsOneWidget);
  });
}
