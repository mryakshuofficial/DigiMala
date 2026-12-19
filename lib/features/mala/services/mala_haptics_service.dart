import 'package:flutter/services.dart';

class MalaHapticsService {
  static const _channel = MethodChannel('app.digimala.mobile/haptics');

  static Future<void> light() => _vibrate('light');
  static Future<void> medium() => _vibrate('medium');

  static Future<void> _vibrate(String strength) async {
    try {
      await _channel.invokeMethod<void>(strength);
    } on PlatformException {
      await HapticFeedback.lightImpact();
    } on MissingPluginException {
      await HapticFeedback.lightImpact();
    }
  }
}
