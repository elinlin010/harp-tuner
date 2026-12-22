import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../services/analytics_service.dart';
import '../services/install_history.dart';
import 'app_theme.dart';

export '../services/install_history.dart' show UpgradeProbe;

const _kThemeKey = kThemeIdKey;

/// Theme resolved in `main()` before the first frame, so the app never flashes
/// the placeholder theme. Null outside the app (tests, previews), in which case
/// [ThemeNotifier] resolves asynchronously instead.
final startupThemeProvider = Provider<TunerThemeData?>((_) => null);

/// Where a theme change came from, for the `theme_changed` event.
enum ThemeChangeSource {
  picker,
  darkMode;

  String get wireName => this == darkMode ? 'dark_mode' : 'picker';
}

final tunerThemeProvider = NotifierProvider<ThemeNotifier, TunerThemeData>(
  ThemeNotifier.new,
);

/// Picks the theme for this launch.
///
/// A saved `theme_id` always wins. Otherwise this is the first launch since the
/// wood themes shipped, and the default depends on who is launching:
///  - a fresh install gets [TunerThemes.maple], the new default;
///  - an existing install, or one we cannot classify, keeps [TunerThemes.linen],
///    the theme it has been seeing all along.
/// The choice is saved so the answer never changes on later launches (a new
/// user's next app update must not flip them back to Linen).
Future<TunerThemeData> resolveStartupTheme({UpgradeProbe? isUpgrade}) async {
  final prefs = await SharedPreferences.getInstance();
  final savedId = prefs.getString(_kThemeKey);
  if (savedId != null) {
    final saved = TunerThemes.all.where((t) => t.id == savedId).firstOrNull;
    if (saved != null) return saved;
  }

  final bool existingUser;
  if (hasPrefsFromEarlierRelease(prefs)) {
    existingUser = true;
  } else {
    existingUser = await (isUpgrade ?? installWasUpdated)() ?? true;
  }

  final theme = existingUser ? TunerThemes.linen : TunerThemes.maple;
  await prefs.setString(_kThemeKey, theme.id);
  return theme;
}

class ThemeNotifier extends Notifier<TunerThemeData> {
  /// Today's date, for [reportInUse]. Tests move it to the next day.
  @visibleForTesting
  static DateTime Function() clock = DateTime.now;

  SharedPreferences? _prefs;

  // The async load when `main()` couldn't resolve the theme in time.
  Future<void>? _loading;
  DateTime? _reportedOn;

  @override
  TunerThemeData build() {
    final startup = ref.read(startupThemeProvider);
    if (startup != null) return startup;
    _loading = _load();
    return TunerThemes.linen;
  }

  Future<void> _load() async {
    try {
      final theme = await resolveStartupTheme();
      if (ref.mounted) state = theme;
    } catch (e) {
      debugPrint('ThemeNotifier: failed to load saved theme: $e');
    }
  }

  /// Logs `theme_in_use` {`theme`} and sets the `theme` user property, at most
  /// once a day while the app stays open. `TunerScreen` calls it when the app
  /// opens and when it comes back to the foreground, so the theme is known for
  /// everyone who opens Harpie, not only for those who tune or switch theme.
  Future<void> reportInUse() async {
    // Before the saved theme is in, the state is only a placeholder.
    await _loading;
    if (!ref.mounted) return;
    final analytics = AnalyticsService.instance;
    // Stats off: leave the day open, so turning them on still reports it.
    if (!analytics.isAvailable || !analytics.isEnabled) return;
    final today = DateUtils.dateOnly(clock());
    if (_reportedOn == today) return;
    _reportedOn = today;
    final id = state.id;
    await analytics.setUserProperty('theme', id);
    await analytics.log('theme_in_use', {'theme': id});
  }

  /// Applies [theme] and saves it. A real change logs `theme_changed`
  /// (`theme`, `from`, `source`: picker or dark_mode) and updates the
  /// `theme` user property.
  Future<void> setTheme(
    TunerThemeData theme, {
    ThemeChangeSource source = ThemeChangeSource.picker,
  }) async {
    final from = state.id;
    state = theme;
    if (from != theme.id) {
      unawaited(AnalyticsService.instance.log('theme_changed', {
        'theme': theme.id,
        'from': from,
        'source': source.wireName,
      }));
      unawaited(AnalyticsService.instance.setUserProperty('theme', theme.id));
    }
    try {
      _prefs ??= await SharedPreferences.getInstance();
      await _prefs!.setString(_kThemeKey, theme.id);
    } catch (e) {
      debugPrint('ThemeNotifier: failed to save theme: $e');
    }
  }

  /// Switches to the paired theme of the other brightness
  /// (Maple ↔ Mahogany, Spruce ↔ Walnut, Linen ↔ Blueprint, Milk ↔ Void,
  /// Cobalt ↔ Charcoal).
  Future<void> toggleDarkMode() async {
    final goingDark = state.brightness != Brightness.dark;
    final next =
        TunerThemes.darkModePairs[state.id] ??
        (goingDark ? TunerThemes.blueprint : TunerThemes.linen);
    await setTheme(next, source: ThemeChangeSource.darkMode);
  }
}
