import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';

/// Sends crashes and uncaught errors to Firebase Crashlytics.
///
/// Native crashes (Swift/Objective-C, Java/Kotlin) are caught by the
/// Crashlytics SDK itself once Firebase is initialized. This adds the Dart
/// side: uncaught Flutter framework errors and uncaught async errors.
///
/// Like [FeedbackService], it degrades to a no-op when Firebase isn't
/// configured, and never throws. Collection is off in debug builds so local
/// development doesn't pollute the dashboard.
class CrashReportingService {
  CrashReportingService._();

  static bool _enabled = false;

  /// Records a handled error (e.g. a mic start-up failure the UI recovered
  /// from) so we can see which platform errors users hit. No-op until
  /// [install] has enabled Crashlytics, so tests and debug builds skip it.
  static void recordNonFatal(Object error, StackTrace? stack,
      {String? reason}) {
    if (!_enabled) return;
    try {
      FirebaseCrashlytics.instance
          .recordError(error, stack, reason: reason, fatal: false)
          .catchError((_) {});
    } catch (_) {}
  }

  /// Hooks Crashlytics into Flutter's error handlers. Call once, after
  /// Firebase has been initialized (see `FeedbackService.tryInitialize`).
  static Future<void> install() async {
    try {
      if (Firebase.apps.isEmpty) return;
      final crashlytics = FirebaseCrashlytics.instance;
      await crashlytics.setCrashlyticsCollectionEnabled(!kDebugMode);
      if (kDebugMode) return;

      // Errors thrown while building, laying out or painting. Flutter
      // recovers from most of these (red/grey box), so they're non-fatal
      // unless the framework marks them otherwise.
      final previousFlutterHandler = FlutterError.onError;
      FlutterError.onError = (details) {
        crashlytics.recordFlutterError(details);
        previousFlutterHandler?.call(details);
      };

      // Uncaught errors outside the framework (async gaps, timers, platform
      // channel callbacks). Returning true marks them handled, which is what
      // Flutter already does in release builds: the app keeps running.
      PlatformDispatcher.instance.onError = (error, stack) {
        crashlytics.recordError(error, stack, fatal: true);
        return true;
      };
      _enabled = true;
    } catch (e) {
      debugPrint('CrashReportingService: Crashlytics unavailable ($e)');
    }
  }
}
