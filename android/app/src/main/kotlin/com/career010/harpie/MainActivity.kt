package com.career010.harpie

import android.content.Context
import android.media.AudioManager
import android.os.Bundle
import android.provider.Settings
import com.google.firebase.analytics.FirebaseAnalytics
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    // Google's test devices (Play's pre-launch report opens every build
    // uploaded to a testing track; Firebase Test Lab) set this system setting.
    private fun isTestLab(): Boolean =
        Settings.System.getString(contentResolver, "firebase.test.lab") == "true"

    override fun onCreate(savedInstanceState: Bundle?) {
        // Before the first frame, so their sessions never reach Analytics as
        // users of an unreleased version. lib/services/analytics_service.dart
        // keeps it off on these devices whatever the user setting says.
        if (isTestLab()) {
            FirebaseAnalytics.getInstance(this).setAnalyticsCollectionEnabled(false)
        }
        super.onCreate(savedInstanceState)
    }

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
                    // Asked before listening starts by itself.
                    "isOtherAudioPlaying" -> {
                        val audio = getSystemService(Context.AUDIO_SERVICE) as AudioManager
                        result.success(audio.isMusicActive)
                    }
                    else -> result.notImplemented()
                }
            }

        // Lets the Dart side keep Analytics off on Google's test devices.
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.harptuner/test_lab")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "isTestLab" -> result.success(isTestLab())
                    else -> result.notImplemented()
                }
            }
    }
}
