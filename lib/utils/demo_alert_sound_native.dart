import 'package:flutter/services.dart';

const _channel = MethodChannel('oxro_partner/demo_order_alert');

Future<void> playDemoAlert({bool sound = true, bool vibration = true}) async {
  // Existing native bridge may play sound and vibrate together. Use it only
  // when both are allowed, so the user's independent settings are respected.
  if (sound && vibration) {
    try {
      await _channel.invokeMethod<void>('play');
      return;
    } on PlatformException {
      // Fall back to Flutter system feedback.
    } on MissingPluginException {
      // Fall back to Flutter system feedback.
    }
  }
  if (sound) await SystemSound.play(SystemSoundType.alert);
  if (vibration) await HapticFeedback.mediumImpact();
}
