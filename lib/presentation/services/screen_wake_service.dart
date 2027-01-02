import 'dart:io';

import 'package:flutter/services.dart';

/// Zero-dependency wrapper over Android's `FLAG_KEEP_SCREEN_ON`.
/// Safely acts as a no-op on desktop and headless test environments.
final class ScreenWakeService {
  const ScreenWakeService._();

  static const MethodChannel _channel =
      MethodChannel('io.github.yisus.nexo/screen_wakelock');

  static Future<void> setKeepScreenOn(bool enabled) async {
    if (!Platform.isAndroid) {
      return;
    }
    try {
      await _channel.invokeMethod<bool>(
        'setKeepScreenOn',
        <String, dynamic>{'enabled': enabled},
      );
    } on MissingPluginException {
      // Safe no-op in tests or environments without the channel.
    } on PlatformException {
      // Never disrupt playback or lyrics UI if the platform declines the flag.
    }
  }
}
