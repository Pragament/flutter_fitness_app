// Run with: flutter test tool/store_screenshots_test.dart
// Captures real Flutter widgets with generic, non-personal demonstration data.
import 'dart:io';
import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:prefs/prefs.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:just_another_workout_timer/generated/l10n.dart';
import 'package:just_another_workout_timer/layouts/workout_runner.dart';
import 'package:just_another_workout_timer/layouts/workout_builder.dart';
import 'package:just_another_workout_timer/utils/timetable.dart';
import 'package:just_another_workout_timer/utils/tts_helper.dart';
import 'package:just_another_workout_timer/utils/sound_helper.dart';
import 'package:just_another_workout_timer/utils/workout.dart';

void main() {
  testWidgets('Generate generic store screenshots', (tester) async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMessageHandler(
            'dev.flutter.pigeon.wakelock_plus_platform_interface.WakelockPlusApi.toggle',
            (message) async =>
                const StandardMessageCodec().encodeMessage(<Object?>[null]));
    final oldShadows = debugDisableShadows;
    debugDisableShadows = false;
    addTearDown(() => debugDisableShadows = oldShadows);
    final config =
        jsonDecode(File('.dart_tool/package_config.json').readAsStringSync());
    final flutter =
        (config['packages'] as List).firstWhere((p) => p['name'] == 'flutter');
    final sdk =
        Directory.fromUri(Uri.parse(flutter['rootUri'])).parent.parent.path;
    await tester.runAsync(() async {
      for (final family in ['Roboto', 'MaterialIcons']) {
        final loader = FontLoader(family);
        final names = family == 'Roboto'
            ? ['Roboto-Regular.ttf', 'Roboto-Bold.ttf']
            : ['MaterialIcons-Regular.otf'];
        for (final name in names) {
          loader.addFont(File('$sdk/bin/cache/artifacts/material_fonts/$name')
              .readAsBytes()
              .then((b) => ByteData.sublistView(b)));
        }
        await loader.load();
      }
    });
    SharedPreferences.setMockInitialValues({});
    await Prefs.init();
    await Prefs.setBool('wakelock', false);
    await Prefs.setBool('ticks', false);
    await Prefs.setBool('halftime', false);
    await Prefs.setBool('expanded_setlist', false);
    await Prefs.setString('sound', 'none');
    TTSHelper.available = false;
    TTSHelper.useTTS = false;
    SoundHelper.useSound = false;
    tester.view.devicePixelRatio = 3;
    tester.view.physicalSize = const Size(1080, 1920);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final key = GlobalKey();
    final workout = Workout(title: 'Full body basics', sets: [
      Set(repetitions: 3, exercises: [
        Exercise(
            name: 'Glute bridge',
            duration: 30,
            gifId: 'glute-bridge',
            setup: 'Lie on your back with knees bent and feet flat.',
            steps: 'Lift your hips, pause, then lower with control.',
            formCues: 'Keep your ribs relaxed and feet planted.'),
        Exercise(name: 'Rest', duration: 15),
        Exercise(name: 'Sit to stand', duration: 30, gifId: 'sit-to-stand'),
      ]),
    ]);
    Widget app(Widget home) => RepaintBoundary(
        key: key,
        child: MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: ThemeData(
                useMaterial3: true,
                colorSchemeSeed: Colors.blue,
                cardTheme: const CardThemeData(elevation: 4)),
            localizationsDelegates: const [S.delegate],
            home: home));
    Future<void> capture(String name,
        {double ratio = 3, String? output}) async {
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 300)));
      await tester.pump(const Duration(milliseconds: 400));
      expect(tester.takeException(), isNull);
      final boundary =
          key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      await tester.runAsync(() async {
        final image = await boundary.toImage(pixelRatio: ratio);
        final data = await image.toByteData(format: ui.ImageByteFormat.png);
        final file = File(output ??
            'fastlane/metadata/android/en-US/images/phoneScreenshots/$name.png');
        await file.parent.create(recursive: true);
        await file.writeAsBytes(data!.buffer.asUint8List());
        image.dispose();
      });
    }

    await tester.pumpWidget(app(WorkoutPage(workout: workout)));
    await tester.pump();
    final timetable = Provider.of<Timetable>(
        tester.element(find.byType(WorkoutPageContent)),
        listen: false);
    timetable.timerStart();
    await tester.pump(const Duration(seconds: 10));
    timetable.timerStop();
    await capture('01-workout');
    tester.view.physicalSize = const Size(1920, 1080);
    await tester.pump();
    await capture('02-landscape');
    await tester.pumpWidget(const SizedBox.shrink());
    tester.view.physicalSize = const Size(1080, 1920);
    await tester
        .pumpWidget(app(BuilderPage(workout: workout, newWorkout: false)));
    await tester.pump();
    await capture('03-editor');
    await tester.pumpWidget(const SizedBox.shrink());
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1024, 500);
    await tester.pumpWidget(app(const Material(
      color: Color(0xff173e35),
      child: Padding(
          padding: EdgeInsets.all(60),
          child: Row(children: [
            Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                  Text('fitness with',
                      style: TextStyle(color: Color(0xffdbed98), fontSize: 32)),
                  Text('TechNikh',
                      style: TextStyle(
                          color: Colors.white,
                          fontSize: 64,
                          fontWeight: FontWeight.bold)),
                  SizedBox(height: 24),
                  Text('Your plan. Your pace.',
                      style: TextStyle(color: Colors.white, fontSize: 28)),
                  SizedBox(height: 24),
                  Text('TIMERS  /  EXERCISE GIFs  /  SPOKEN CUES',
                      style: TextStyle(color: Color(0xffdbed98), fontSize: 15)),
                ])),
            SizedBox(width: 40),
            Icon(Icons.timer_outlined, size: 210, color: Color(0xffdbed98)),
          ])),
    )));
    await capture('feature',
        ratio: 1,
        output: 'fastlane/metadata/android/en-US/images/featureGraphic.png');
    await tester.pumpWidget(const SizedBox.shrink());
    tester.view.physicalSize = const Size(512, 512);
    final icon = File('assets/ic_launcher.png').readAsBytesSync();
    await tester.pumpWidget(app(ColoredBox(
        color: const Color(0xff2e3440),
        child: Image.memory(icon, fit: BoxFit.contain))));
    await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 300)));
    await tester.pump();
    await capture('icon',
        ratio: 1, output: 'fastlane/metadata/android/en-US/images/icon.png');
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    debugDisableShadows = oldShadows;
  });
}
