import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prefs/prefs.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:just_another_workout_timer/utils/tts_helper.dart';
import 'package:just_another_workout_timer/utils/workout.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('flutter_tts');
  var voices = <Map<String, dynamic>>[];
  final calls = <MethodCall>[];
  setUp(() async {
    SharedPreferences.setMockInitialValues({'sound': 'tts'});
    await Prefs.init();
    await Prefs.setString('sound', 'tts');
    for (final field in Exercise.detailLabels.keys) {
      await Prefs.setBool('tts_auto_$field', false);
    }
    calls.clear();
    voices = [
      {
        'name': 'English voice',
        'locale': 'en-US',
        'quality': 400,
        'network_required': false
      },
    ];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
      calls.add(call);
      if (call.method == 'getEngines') return ['speech.engine'];
      if (call.method == 'getVoices') return voices;
      return 1;
    });
  });
  tearDown(() async {
    await TTSHelper.stopInstructions();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
  });
  test('Android metadata is read by key and engine is stored separately',
      () async {
    await TTSHelper.init();
    expect(TTSHelper.available, isTrue);
    expect(TTSHelper.voices.single.locale, 'en-US');
    expect(Prefs.getString('tts_engine'), 'speech.engine');
    expect(Prefs.getString('tts_voice'), 'English voice');
    expect(calls.any((call) => call.method == 'speak'), isFalse);
  });
  test('Retry recovers from missing voices with a valid locale fallback',
      () async {
    voices = [];
    await TTSHelper.init();
    expect(TTSHelper.available, isFalse);
    voices = [
      {'locale': 'en-GB', 'quality': 400, 'name': 'British voice'}
    ];
    await TTSHelper.init();
    expect(TTSHelper.available, isTrue);
    expect(Prefs.getString('tts_lang'), 'en-GB');
    expect(Prefs.getString('tts_voice'), 'British voice');
  });
  String spokenText(MethodCall call) => call.arguments is Map
      ? (call.arguments as Map)['text'] as String
      : call.arguments as String;

  test(
      'Read all includes six fields in order and single-field narration skips empty text',
      () async {
    await TTSHelper.init();
    final exercise = Exercise(
        name: 'Bridge',
        setup: 'Lie down',
        steps: 'Lift hips',
        formCues: 'Keep aligned',
        commonMistakes: 'Avoid arching',
        setsAndReps: 'Six repetitions',
        makingItHarder: 'Add repetitions');
    expect(await TTSHelper.readInstructions(exercise), isTrue);
    expect(TTSHelper.instructionSubtitle.value!.field, 'Setup');
    expect(TTSHelper.instructionSubtitle.value!.text, 'Lie down');
    expect(TTSHelper.instructionOwner.value, exercise.id);
    for (var i = 0; i < 6; i++) {
      await TTSHelper.flutterTts
          .platformCallHandler(const MethodCall('speak.onComplete'));
      await Future<void>.delayed(Duration.zero);
    }
    expect(
        calls
            .where((call) => call.method == 'speak')
            .map(spokenText)
            .join('. '),
        'Bridge. Setup. Lie down. Steps. Lift hips. Form cues. Keep aligned. Common mistakes. Avoid arching. Sets and reps. Six repetitions. Making it harder. Add repetitions');
    expect(TTSHelper.instructionOwner.value, isNull);
    expect(TTSHelper.instructionSubtitle.value, isNull);
    expect(await TTSHelper.readInstructions(exercise, field: 'steps'), isTrue);
    expect(spokenText(calls.lastWhere((call) => call.method == 'speak')),
        'Steps. Lift hips');
    expect(
        await TTSHelper.readInstructions(Exercise(), field: 'setup'), isFalse);
  });

  test(
      'Long instructions are chunked and timer announcements cancel remaining narration',
      () async {
    await TTSHelper.init();
    final exercise = Exercise(steps: 'A long instruction. ' * 400);
    expect(await TTSHelper.readInstructions(exercise), isTrue);
    expect(spokenText(calls.lastWhere((call) => call.method == 'speak')).length,
        lessThanOrEqualTo(3000));
    final before = calls.where((call) => call.method == 'speak').length;
    await TTSHelper.flutterTts
        .platformCallHandler(const MethodCall('speak.onComplete'));
    await Future<void>.delayed(Duration.zero);
    expect(calls.where((call) => call.method == 'speak').length, before + 1);
    TTSHelper.speak('Next exercise');
    await Future<void>.delayed(Duration.zero);
    expect(TTSHelper.instructionOwner.value, isNull);
    expect(spokenText(calls.lastWhere((call) => call.method == 'speak')),
        'Next exercise');
    final after = calls.where((call) => call.method == 'speak').length;
    await TTSHelper.flutterTts
        .platformCallHandler(const MethodCall('speak.onComplete'));
    expect(calls.where((call) => call.method == 'speak').length, after);
  });

  test('Muted TTS never reads instructions', () async {
    await TTSHelper.init();
    TTSHelper.useTTS = false;
    expect(await TTSHelper.readInstructions(Exercise(setup: 'Setup text')),
        isFalse);
    expect(calls.where((call) => call.method == 'speak'), isEmpty);
  });
  test(
      'Automatic playback reads only selected, nonempty fields in canonical order',
      () async {
    await TTSHelper.init();
    await Prefs.setBool('tts_auto_setup', true);
    await Prefs.setBool('tts_auto_formCues', true);
    await Prefs.setBool('tts_auto_makingItHarder', true);
    final exercise = Exercise(
        name: 'Bridge',
        setup: 'Lie down',
        steps: 'Do not read this',
        formCues: 'Keep aligned',
        commonMistakes: 'Do not read this either');
    await TTSHelper.announceExercise(exercise);
    expect(spokenText(calls.lastWhere((call) => call.method == 'speak')),
        'Bridge. Setup. Lie down');
    expect(TTSHelper.instructionSubtitle.value!.field, 'Setup');
    await TTSHelper.flutterTts
        .platformCallHandler(const MethodCall('speak.onComplete'));
    await Future<void>.delayed(Duration.zero);
    expect(TTSHelper.instructionSubtitle.value!.field, 'Form cues');
    expect(spokenText(calls.lastWhere((call) => call.method == 'speak')),
        'Form cues. Keep aligned');
    expect(TTSHelper.readingAutomatically, isTrue);
    expect(TTSHelper.instructionOwner.value, exercise.id);
    TTSHelper.speak('3');
    await Future<void>.delayed(Duration.zero);
    expect(TTSHelper.instructionOwner.value, isNull);
    expect(TTSHelper.readingAutomatically, isFalse);
    expect(TTSHelper.instructionSubtitle.value, isNull);
    expect(spokenText(calls.lastWhere((call) => call.method == 'speak')), '3');
  });

  test(
      'Automatic playback defaults off and blank selected fields announce name only',
      () async {
    await TTSHelper.init();
    expect(TTSHelper.automaticInstructionFields, isEmpty);
    await TTSHelper.announceExercise(
        Exercise(name: 'Bridge', setup: 'Do not read'));
    await Future<void>.delayed(Duration.zero);
    expect(spokenText(calls.lastWhere((call) => call.method == 'speak')),
        'Bridge');
    await Prefs.setBool('tts_auto_setup', true);
    await TTSHelper.announceExercise(Exercise(name: 'Rest'));
    await Future<void>.delayed(Duration.zero);
    expect(
        spokenText(calls.lastWhere((call) => call.method == 'speak')), 'Rest');
    expect(TTSHelper.instructionOwner.value, isNull);
  });
}
