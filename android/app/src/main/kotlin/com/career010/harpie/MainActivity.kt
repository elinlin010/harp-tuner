package com.career010.harpie

import android.content.Context
import android.media.AudioManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        // Media volume (0…1) so a reference-mode string tap can warn when the
        // tone would be silent. audioplayers plays on the music stream.
        // See lib/services/audio_output_service.dart.
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.harptuner/audio_output")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "getVolume" -> {
                        val audio = getSystemService(Context.AUDIO_SERVICE) as AudioManager
                        val max = audio.getStreamMaxVolume(AudioManager.STREAM_MUSIC)
                        val current = audio.getStreamVolume(AudioManager.STREAM_MUSIC)
                        result.success(if (max > 0) current.toDouble() / max else 1.0)
                    }
                    else -> result.notImplemented()
                }
            }
    }
}
