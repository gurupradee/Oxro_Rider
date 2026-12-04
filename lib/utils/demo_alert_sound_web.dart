// Browser playback may require a prior user interaction.
import 'dart:js_interop';

import 'package:web/web.dart' as web;

Future<void> playDemoAlert({bool sound = true, bool vibration = true}) async {
  // Browser haptics are not implemented; sound follows the saved mode.
  if (!sound) return;
  try {
    final audio = web.HTMLAudioElement()
      ..src = 'assets/assets/audio/oxro_order_alert.wav'
      ..preload = 'auto'
      ..volume = 0.85;
    await audio.play().toDart;
  } catch (_) {
    // Autoplay may be blocked; the order popup still works.
  }
}
