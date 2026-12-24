import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prefs/prefs.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:just_another_workout_timer/utils/subtitle_appearance.dart';
import 'package:just_another_workout_timer/widgets/subtitle_appearance_settings.dart';
import 'package:just_another_workout_timer/widgets/instruction_subtitles.dart';
import 'package:just_another_workout_timer/utils/tts_helper.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await Prefs.init();
    await SubtitleAppearanceStore.save(const SubtitleAppearance());
  });
  test('All appearance values persist and reload', () async {
    const value = SubtitleAppearance(
        position: 'top',
        foreground: Colors.yellow,
        background: Color(0x990000FF),
        size: 28,
        font: 'WorkoutNotoSans',
        bold: true);
    await SubtitleAppearanceStore.save(value);
    SubtitleAppearanceStore.current.value = const SubtitleAppearance();
    SubtitleAppearanceStore.load();
    final restored = SubtitleAppearanceStore.current.value;
    expect(restored.position, 'top');
    expect(restored.foreground.toARGB32(), Colors.yellow.toARGB32());
    expect(restored.background, const Color(0x990000FF));
    expect(restored.size, 28);
    expect(restored.font, 'WorkoutNotoSans');
    expect(restored.bold, isTrue);
  });
  testWidgets(
      'Settings save position, font, bold and color; cancel keeps saved settings',
      (tester) async {
    await tester.pumpWidget(
        const MaterialApp(home: Scaffold(body: SubtitleAppearanceSettings())));
    await tester.tap(find.text('Subtitle appearance'));
    await tester.pumpAndSettle();
    expect(find.byType(SubtitlePanel), findsOneWidget);
    await tester.tap(find.byType(DropdownButtonFormField<String>).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Top').last);
    await tester.pumpAndSettle();
    await tester
        .ensureVisible(find.byType(DropdownButtonFormField<String>).last);
    await tester.tap(find.byType(DropdownButtonFormField<String>).last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Monospace').last);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Bold'));
    await tester.tap(find.text('Bold'));
    await tester.pump();
    await tester.ensureVisible(find.byTooltip('Text color: Yellow'));
    await tester.tap(find.byTooltip('Text color: Yellow'));
    await tester.pump();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(SubtitleAppearanceStore.current.value.position, 'top');
    expect(SubtitleAppearanceStore.current.value.font, 'monospace');
    expect(SubtitleAppearanceStore.current.value.bold, isTrue);
    expect(SubtitleAppearanceStore.current.value.foreground, Colors.yellow);
    await tester.tap(find.text('Subtitle appearance'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Reset'));
    await tester.pump();
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(SubtitleAppearanceStore.current.value.position, 'top');
  });
  testWidgets('Rendered captions apply configured colors, size, font and bold',
      (tester) async {
    const appearance = SubtitleAppearance(
        foreground: Colors.yellow,
        background: Colors.blue,
        size: 24,
        font: 'monospace',
        bold: true);
    await tester.pumpWidget(const MaterialApp(
        home: Scaffold(
            body: SubtitlePanel(
      subtitle: InstructionSubtitle('Steps', 'Movement instruction'),
      appearance: appearance,
    ))));
    final text = tester.widget<Text>(find.text('Movement instruction'));
    expect(text.style!.fontFamily, 'monospace');
    expect(text.style!.fontSize, 24);
    expect(text.style!.fontWeight, FontWeight.bold);
    expect(text.style!.color, Colors.yellow);
    final panel =
        tester.widget<Container>(find.byKey(const ValueKey('subtitle-panel')));
    expect((panel.decoration! as BoxDecoration).color, Colors.blue);
    expect(tester.takeException(), isNull);
  });
}
