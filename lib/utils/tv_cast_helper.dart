import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

class TvCastHelper {
  static const _channel = MethodChannel('workout_timer/tv_cast');

  static bool get supported =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  static Future<bool> openSettings() async {
    if (!supported) return false;
    try {
      return await _channel.invokeMethod<bool>('openCastSettings') ?? false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }
}
