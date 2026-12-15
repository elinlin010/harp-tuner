import 'package:flutter/foundation.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Keys earlier releases write on user action. Any one present proves this
/// install ran an older release. Their absence proves nothing: a user who
/// never opened settings has none, which is why callers also ask the platform
/// whether the app was updated rather than freshly installed
/// ([installWasUpdated]).
const kLegacyPrefKeys = [
  'app_locale',
  'tuner_a4_hz',
  'tuner_prefer_flats',
  'tuner_show_octave',
  'tuner_harp_type',
  'tuner_lever_string_count',
  'tuner_show_tuning_reminder',
];

/// Written on the first launch of every release since the wood themes
/// (`resolveStartupTheme`), so it marks an install that ran one of them.
const kThemeIdKey = 'theme_id';

/// Reports whether this install is an update of an earlier release (true), a
/// fresh install (false), or unknown (null).
typedef UpgradeProbe = Future<bool?> Function();

/// True when [prefs] hold anything an earlier release wrote: the theme it
/// saved on its first launch, or a setting the user changed.
bool hasPrefsFromEarlierRelease(SharedPreferences prefs) =>
    prefs.containsKey(kThemeIdKey) || kLegacyPrefKeys.any(prefs.containsKey);

/// Asks the platform whether the app was updated since it was installed.
///
/// Android: firstInstallTime == lastUpdateTime until the first update.
/// iOS: Documents-folder creation (install) vs app-bundle mtime (last update).
/// A fresh install lands both within seconds; the margin absorbs that.
Future<bool?> installWasUpdated() async {
  try {
    final info = await PackageInfo.fromPlatform();
    final installed = info.installTime;
    final updated = info.updateTime;
    if (installed == null || updated == null) return null;
    return updated.difference(installed) > const Duration(minutes: 10);
  } catch (e) {
    debugPrint('installWasUpdated: install-time probe failed: $e');
    return null;
  }
}
