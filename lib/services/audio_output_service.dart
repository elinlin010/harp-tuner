import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Reads the device's media volume, so a reference-mode tap that plays a
/// string can warn the user when they would hear nothing.
///
/// Native side: `com.harptuner/audio_output`, method `getVolume` → a double in
/// 0…1. iOS reads `AVAudioSession.outputVolume` (`AppDelegate.swift`);
/// Android reads the music stream, which `audioplayers` plays on
/// (`MainActivity.kt`).
///
/// Also says whether another app is playing audio (`isOtherAudioPlaying` →
/// bool; `AVAudioSession.isOtherAudioPlaying`, `AudioManager.isMusicActive`),
/// so listening that starts by itself never cuts someone's music: on iOS the
/// microphone's audio session stops it.
///
/// Never throws and never reports muted on doubt: an unknown volume (missing
/// plugin, platform error) counts as audible, so a broken check can't nag.
class AudioOutputService {
  static const _channel = MethodChannel('com.harptuner/audio_output');

  Future<bool> isMuted() async {
    try {
      final volume = await _channel.invokeMethod<double>('getVolume');
      return volume != null && volume <= 0;
    } catch (e) {
      debugPrint('AudioOutputService: could not read volume: $e');
      return false;
    }
  }

  /// Whether another app is playing. Unknown counts as playing: not starting
  /// by itself costs one tap, cutting music is worse.
  Future<bool> isOtherAudioPlaying() async {
    try {
      return await _channel.invokeMethod<bool>('isOtherAudioPlaying') ?? true;
    } catch (e) {
      debugPrint('AudioOutputService: could not read other audio: $e');
      return true;
    }
  }
}
