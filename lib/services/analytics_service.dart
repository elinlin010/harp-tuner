import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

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
/// choice across launches.
///
/// Degrades like [FeedbackService]: until [attachFirebase] runs (Firebase
/// configured and initialised), every call is a no-op. Never throws.
class AnalyticsService {
  AnalyticsService._();
  static final AnalyticsService instance = AnalyticsService._();

  AnalyticsSink? _sink;
  bool _enabled = true;

  bool get isAvailable => _sink != null;
  bool get isEnabled => _enabled;

  @visibleForTesting
  set sinkForTest(AnalyticsSink? sink) {
    _sink = sink;
    _enabled = true;
  }

  /// Call once Firebase.initializeApp() succeeded.
  Future<void> attachFirebase() async {
    if (_sink != null) return;
    try {
      _sink = _FirebaseSink();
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
  }

  /// Applies the user's "Share anonymous usage stats" choice.
  Future<void> setEnabled(bool enabled) async {
    _enabled = enabled;
    final sink = _sink;
    if (sink == null) return;
    try {
      await sink.setCollectionEnabled(enabled);
    } catch (e) {
      debugPrint('AnalyticsService: setEnabled failed: $e');
    }
  }

  Future<void> log(String name, [Map<String, Object> params = const {}]) async {
    final sink = _sink;
    if (sink == null || !_enabled) return;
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
    if (sink == null || !_enabled) return;
    try {
      await sink.setUserProperty(name, value);
    } catch (e) {
      debugPrint('AnalyticsService: setUserProperty $name failed: $e');
    }
  }
}
