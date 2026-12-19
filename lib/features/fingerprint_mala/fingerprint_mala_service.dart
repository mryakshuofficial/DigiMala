import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/preferences/app_preferences.dart';

final fingerprintMalaServiceProvider = Provider<FingerprintMalaService>(
  (ref) => const FingerprintMalaService(),
);

final fingerprintMalaSettingsProvider =
    NotifierProvider<
      FingerprintMalaSettingsController,
      FingerprintMalaSettings
    >(FingerprintMalaSettingsController.new);

class FingerprintMalaCapability {
  const FingerprintMalaCapability({
    required this.supported,
    this.fingerprintSensorAvailable = false,
    this.swipeGestureSupported = false,
    this.gestureSupportKnown = false,
    this.accessibilityEnabled = false,
    this.androidSdk,
    this.requiresAccessibility = false,
    this.reason,
  });

  final bool supported;
  final bool fingerprintSensorAvailable;
  final bool swipeGestureSupported;
  final bool gestureSupportKnown;
  final bool accessibilityEnabled;
  final int? androidSdk;
  final bool requiresAccessibility;
  final String? reason;
}

class FingerprintMalaSettings {
  const FingerprintMalaSettings({
    required this.enabled,
    required this.vibrationEnabled,
  });

  final bool enabled;
  final bool vibrationEnabled;

  FingerprintMalaSettings copyWith({bool? enabled, bool? vibrationEnabled}) =>
      FingerprintMalaSettings(
        enabled: enabled ?? this.enabled,
        vibrationEnabled: vibrationEnabled ?? this.vibrationEnabled,
      );
}

class FingerprintMalaSettingsController
    extends Notifier<FingerprintMalaSettings> {
  static const _enabledKey = 'digimala.fingerprint_mala.enabled.v1';
  static const _vibrationKey = 'digimala.fingerprint_mala.vibration.v1';

  @override
  FingerprintMalaSettings build() {
    final prefs = ref.watch(sharedPreferencesProvider);
    return FingerprintMalaSettings(
      enabled: prefs.getBool(_enabledKey) ?? false,
      vibrationEnabled: prefs.getBool(_vibrationKey) ?? true,
    );
  }

  Future<void> setEnabled(bool value) async {
    state = state.copyWith(enabled: value);
    await ref.read(sharedPreferencesProvider).setBool(_enabledKey, value);
  }

  Future<void> setVibrationEnabled(bool value) async {
    state = state.copyWith(vibrationEnabled: value);
    await ref.read(sharedPreferencesProvider).setBool(_vibrationKey, value);
  }
}

class FingerprintMalaService {
  const FingerprintMalaService();

  static const _channel = MethodChannel('app.digimala.mobile/fingerprint_mala');
  static final _gestureController = StreamController<String>.broadcast();
  static var _handlerInstalled = false;

  Future<FingerprintMalaCapability> capability() async {
    _ensureHandler();
    try {
      final result = await _channel.invokeMapMethod<String, Object?>(
        'capability',
      );
      return FingerprintMalaCapability(
        supported: result?['supported'] == true,
        fingerprintSensorAvailable:
            result?['fingerprintSensorAvailable'] == true,
        swipeGestureSupported: result?['swipeGestureSupported'] == true,
        gestureSupportKnown: result?['gestureSupportKnown'] == true,
        accessibilityEnabled: result?['accessibilityEnabled'] == true,
        androidSdk: (result?['androidSdk'] as num?)?.toInt(),
        requiresAccessibility: result?['requiresAccessibility'] == true,
        reason: result?['reason'] as String?,
      );
    } on MissingPluginException {
      return const FingerprintMalaCapability(
        supported: false,
        reason: 'native_channel_missing',
      );
    } on PlatformException catch (error) {
      return FingerprintMalaCapability(supported: false, reason: error.code);
    }
  }

  Stream<String> get gestures {
    _ensureHandler();
    return _gestureController.stream;
  }

  Future<void> openAccessibilitySettings() async {
    await _channel.invokeMethod<void>('openAccessibilitySettings');
  }

  static void _ensureHandler() {
    if (_handlerInstalled) return;
    _handlerInstalled = true;
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'fingerprintGesture') {
        final args = call.arguments;
        if (args is Map) {
          final gesture = args['gesture'] as String?;
          if (gesture != null) _gestureController.add(gesture);
        }
      }
    });
  }
}
