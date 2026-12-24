import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:just_another_workout_timer/widgets/tv_cast_button.dart';

void main() {
  const channel = MethodChannel('workout_timer/tv_cast');
  tearDown(() {
    debugDefaultTargetPlatformOverride = null;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
  });

  testWidgets(
      'Android casting opens settings only after confirmation and pauses workout',
      (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    var paused = false;
    var opened = false;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
      expect(call.method, 'openCastSettings');
      expect(paused, isTrue);
      opened = true;
      return true;
    });
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            appBar: AppBar(actions: [
      TvCastButton(onOpenSettings: () => paused = true),
    ]))));
    await tester.tap(find.byTooltip('Cast to TV'));
    await tester.pumpAndSettle();
    expect(opened, isFalse);
    await tester.tap(find.text('Open cast settings'));
    await tester.pumpAndSettle();
    expect(opened, isTrue);
    expect(paused, isTrue);
    debugDefaultTargetPlatformOverride = null;
  });

  testWidgets('Missing cast settings shows actionable fallback',
      (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async => false);
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(appBar: AppBar(actions: const [TvCastButton()]))));
    await tester.tap(find.byTooltip('Cast to TV'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Open cast settings'));
    await tester.pumpAndSettle();
    expect(
        find.textContaining('Cast settings are unavailable.'), findsOneWidget);
    debugDefaultTargetPlatformOverride = null;
  });

  testWidgets('Cast button is hidden on iOS', (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    await tester.pumpWidget(const MaterialApp(home: TvCastButton()));
    expect(find.byIcon(Icons.cast), findsNothing);
    debugDefaultTargetPlatformOverride = null;
  });
}
