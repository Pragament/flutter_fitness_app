import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prefs/prefs.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:just_another_workout_timer/utils/tts_helper.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('flutter_tts');
  var voices = <Map<String, dynamic>>[];
  final calls = <MethodCall>[];
  setUp(() async {
    SharedPreferences.setMockInitialValues({'sound': 'tts'});
    await Prefs.init();
    calls.clear();
    voices = [
      {'name': 'English voice', 'locale': 'en-US', 'quality': 400, 'network_required': false},
    ];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
      calls.add(call);
      if (call.method == 'getEngines') return ['speech.engine'];
      if (call.method == 'getVoices') return voices;
      return 1;
    });
  });
  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(channel, null);
  });
  test('Android metadata is read by key and engine is stored separately', () async {
    await TTSHelper.init();
    expect(TTSHelper.available, isTrue);
    expect(TTSHelper.voices.single.locale, 'en-US');
    expect(Prefs.getString('tts_engine'), 'speech.engine');
    expect(Prefs.getString('tts_voice'), 'English voice');
    expect(calls.any((call) => call.method == 'speak'), isFalse);
  });
  test('Retry recovers from missing voices with a valid locale fallback', () async {
    voices = [];
    await TTSHelper.init();
    expect(TTSHelper.available, isFalse);
    voices = [{'locale': 'en-GB', 'quality': 400, 'name': 'British voice'}];
    await TTSHelper.init();
    expect(TTSHelper.available, isTrue);
    expect(Prefs.getString('tts_lang'), 'en-GB');
    expect(Prefs.getString('tts_voice'), 'British voice');
  });
}
