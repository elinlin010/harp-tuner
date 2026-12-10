import 'dart:async';
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Where the user turned usage stats off: the first-launch notice's
/// "Settings" button, or the settings sheet opened any other way.
enum UsageStatsOffSource {
  notice,
  settings;

  String get wireName => name;
}

/// Writes one opt-out record. The real one adds a Firestore document; tests
/// swap in a recorder (see [AnalyticsService.optOutWriterForTest]).
typedef OptOutWriter = Future<void> Function(Map<String, Object> record);

// `async` + `await`, not `=>`: `add` returns a Future<DocumentReference>, and
// an arrow would hand that future on under the Future<void> type. A failed
// write (e.g. PERMISSION_DENIED) would then reach recordOptOut's catchError,
// whose void handler is not a valid DocumentReference, so Dart throws an
// ArgumentError from the zone and the app crashes.
Future<void> _firestoreOptOutWriter(Map<String, Object> record) async {
  await FirebaseFirestore.instance.collection('usage_stats_off').add({
    ...record,
    'createdAt': FieldValue.serverTimestamp(),
  });
}

/// Where analytics calls go. The real one is Firebase Analytics; tests swap in
/// a recorder (see [AnalyticsService.sinkForTest]).
abstract class AnalyticsSink {
  Future<void> logEvent(String name, Map<String, Object> params);
  Future<void> setUserProperty(String name, String? value);
  Future<void> setCollectionEnabled(bool enabled);
}

class _FirebaseSink implements AnalyticsSink {
  final FirebaseAnalytics _fa = FirebaseAnalytics.instance;

  @override
  Future<void> logEvent(String name, Map<String, Object> params) =>
      _fa.logEvent(name: name, parameters: params);

  @override
  Future<void> setUserProperty(String name, String? value) =>
      _fa.setUserProperty(name: name, value: value);

  @override
  Future<void> setCollectionEnabled(bool enabled) =>
      _fa.setAnalyticsCollectionEnabled(enabled);
}

/// Asks the native side whether this device is one of Google's test devices
/// (Play pre-launch report, Firebase Test Lab). Tests swap in their own
/// answer (see [AnalyticsService.testDeviceDetectorForTest]).
typedef TestDeviceDetector = Future<bool> Function();

const _testLabChannel = MethodChannel('com.harptuner/test_lab');

// Android only: `MainActivity.kt` reads the `firebase.test.lab` system
// setting, which Google sets on its test devices. Anything else (iOS, no
// handler, an error) counts as a real device.
Future<bool> _platformTestDeviceDetector() async {
  if (!Platform.isAndroid) return false;
  try {
    return await _testLabChannel.invokeMethod<bool>('isTestLab') ?? false;
  } catch (e) {
    debugPrint('AnalyticsService: test device check failed: $e');
    return false;
  }
}

/// Anonymous usage analytics (Firebase Analytics, GA4 under the hood).
///
/// What it is for: the weekly growth dashboard (see `plan/METRICS-SETUP.md`)
/// — how many new users get to a first in-tune string, how tuning sessions
/// end, which harps and modes people use, and who comes back.
///
/// Privacy: no advertising ID (IDFA / AAID) and no ad storage — see the
/// native config in `ios/Podfile`, `ios/Runner/Info.plist` and
/// `android/app/src/main/AndroidManifest.xml`. No account, no PII; event
/// parameters are enums and small numbers only. Users can turn it off in
/// settings ("Share anonymous usage stats"); the native SDK persists that
/// choice across launches. A one-time notice on first launch says it's on
/// and offers a way to the switch; turning it off sends one opt-out record
/// ([recordOptOut]).
///
/// Google's test devices never count: every build uploaded to Play's
/// internal testing track is opened by the pre-launch report's devices, which
/// would otherwise show up as users of an unreleased version. On those
/// devices collection stays off whatever the setting says (`MainActivity.kt`
/// turns it off natively before the first frame, [attachFirebase] keeps it
/// off). Crash reporting is unaffected.
///
/// Degrades like [FeedbackService]: until [attachFirebase] runs (Firebase
/// configured and initialised), every call is a no-op. Never throws.
class AnalyticsService {
  AnalyticsService._();
  static final AnalyticsService instance = AnalyticsService._();

  AnalyticsSink? _sink;
  bool _enabled = true;
  OptOutWriter _optOutWriter = _firestoreOptOutWriter;
  TestDeviceDetector _testDeviceDetector = _platformTestDeviceDetector;
  // Completes once [excludeTestDevice] knows; until then it's unknown and
  // [setEnabled] waits for it, so it can't turn collection back on.
  Future<void>? _testDeviceCheck;
  bool _isTestDevice = false;

  bool get isAvailable => _sink != null;

  /// The user's "Share anonymous usage stats" choice.
  bool get isEnabled => _enabled;

  /// True on Google's test devices, where nothing is collected.
  bool get isTestDevice => _isTestDevice;

  bool get _collecting => _enabled && !_isTestDevice;

  @visibleForTesting
  set sinkForTest(AnalyticsSink? sink) {
    _sink = sink;
    _enabled = true;
    _isTestDevice = false;
    _testDeviceCheck = null;
  }

  @visibleForTesting
  set testDeviceDetectorForTest(TestDeviceDetector? detector) =>
      _testDeviceDetector = detector ?? _platformTestDeviceDetector;

  @visibleForTesting
  set optOutWriterForTest(OptOutWriter? writer) =>
      _optOutWriter = writer ?? _firestoreOptOutWriter;

  /// Call once Firebase.initializeApp() succeeded.
  Future<void> attachFirebase() async {
    if (_sink != null) return;
    try {
      _sink = _FirebaseSink();
      // Started first so a setEnabled() during the consent call waits for it.
      unawaited(excludeTestDevice());
      // Usage analytics only: never ads. Mirrors the native defaults so the
      // two can't drift apart.
      await FirebaseAnalytics.instance.setConsent(
        analyticsStorageConsentGranted: true,
        adStorageConsentGranted: false,
        adUserDataConsentGranted: false,
        adPersonalizationSignalsConsentGranted: false,
      );
    } catch (e) {
      debugPrint('AnalyticsService: attach failed: $e');
    }
    await excludeTestDevice();
  }

  /// Turns collection off for good on Google's test devices. Called by
  /// [attachFirebase]; public so tests can run it against a fake sink.
  Future<void> excludeTestDevice() =>
      _testDeviceCheck ??= () async {
        _isTestDevice = await _testDeviceDetector();
        final sink = _sink;
        if (!_isTestDevice || sink == null) return;
        try {
          await sink.setCollectionEnabled(false);
        } catch (e) {
          debugPrint('AnalyticsService: test device opt-out failed: $e');
        }
      }();

  /// Applies the user's "Share anonymous usage stats" choice.
  Future<void> setEnabled(bool enabled) async {
    _enabled = enabled;
    await _testDeviceCheck;
    final sink = _sink;
    if (sink == null) return;
    try {
      await sink.setCollectionEnabled(_collecting);
    } catch (e) {
      debugPrint('AnalyticsService: setEnabled failed: $e');
    }
  }

  /// Reports that the user turned usage stats off, so the dashboard can count
  /// opt-outs. Firebase Analytics can't carry this: once collection stops,
  /// it may drop an event logged just before. So it goes to Firestore (like
  /// in-app feedback), with no user, install or device ID: just where it was
  /// turned off, the platform and the app version. Firestore queues the write
  /// offline and retries; this never waits on the network and never throws.
  Future<void> recordOptOut(UsageStatsOffSource source) async {
    if (_sink == null) return; // no Firebase in this build
    // Play's pre-launch crawler taps through the settings, so its devices
    // would add opt-outs nobody made.
    if (_isTestDevice) return;
    var appVersion = 'unknown';
    try {
      final info = await PackageInfo.fromPlatform();
      appVersion = '${info.version}+${info.buildNumber}';
    } catch (_) {/* leave default */}
    final platform = Platform.isIOS
        ? 'ios'
        : Platform.isAndroid
            ? 'android'
            : 'other';
    // Awaited in a try, not .catchError: catchError's handler must return a
    // value of the future's runtime type, which a void handler can't.
    unawaited(() async {
      try {
        await _optOutWriter({
          'source': source.wireName,
          'platform': platform,
          'appVersion': appVersion,
        });
      } catch (e) {
        debugPrint('AnalyticsService: opt-out record failed: $e');
      }
    }());
  }

  Future<void> log(String name, [Map<String, Object> params = const {}]) async {
    final sink = _sink;
    if (sink == null || !_collecting) return;
    try {
      await sink.logEvent(name, params);
    } catch (e) {
      debugPrint('AnalyticsService: log $name failed: $e');
    }
  }

  /// Logs [name] only the first time on this install (milestones such as the
  /// first in-tune string). The flag is set even while collection is off, so
  /// turning sharing back on later doesn't report an old milestone as new.
  Future<void> logOnce(String name, [Map<String, Object> params = const {}]) async {
    if (_sink == null) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      final key = 'analytics_once_$name';
      if (prefs.getBool(key) == true) return;
      await prefs.setBool(key, true);
    } catch (e) {
      debugPrint('AnalyticsService: logOnce $name flag failed: $e');
      return;
    }
    await log(name, params);
  }

  Future<void> setUserProperty(String name, String? value) async {
    final sink = _sink;
    if (sink == null || !_collecting) return;
    try {
      await sink.setUserProperty(name, value);
    } catch (e) {
      debugPrint('AnalyticsService: setUserProperty $name failed: $e');
    }
  }
}
