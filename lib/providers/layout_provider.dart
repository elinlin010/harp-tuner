import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../services/analytics_service.dart';
import '../services/install_history.dart';

/// Which tuner screen to draw: the classic gauge card, or the device layout
/// (Harpie as a handheld tuner).
enum TunerLayout { classic, device }

/// Where a layout change came from, for the `layout_changed` event's
/// `source`: the one-time offer's "Try it", the Settings layout picker, or
/// the "Switch back" button on the note that follows "Try it".
enum LayoutChangeSource {
  offer('offer'),
  settings('settings'),
  switchBack('switch_back');

  const LayoutChangeSource(this.param);

  /// The value logged, in the snake_case the other event parameters use.
  final String param;
}

/// Which group an install is in, decided once on its first launch of 2.0.0
/// or later and saved as `install_cohort`:
///  - [fresh]: installed on 2.0.0 or later. It only knows the device
///    ("Tuner") layout: it starts there, gets no offer and no layout picker.
///  - [upgrade]: ran a 1.x release first. It keeps the classic layout until it
///    picks the other one, gets the one-time offer and the picker in Settings.
/// Logged as the `install_cohort` user property (`new` / `upgrade`).
enum InstallCohort {
  fresh('new'),
  upgrade('upgrade');

  const InstallCohort(this.param);

  /// The saved and logged value.
  final String param;

  static InstallCohort? parse(String? value) =>
      values.where((c) => c.param == value).firstOrNull;
}

const kInstallCohortKey = 'install_cohort';

/// True from a new install's first launch until its instrument is set: the
/// one-time instrument question is still to be asked. Installs from before
/// the question existed never have it. TunerNotifier reads and clears it.
const kInstrumentQuestionDueKey = 'instrument_question_due';

/// The install's cohort, resolved in `main()` before the first frame (so a
/// new install opens straight onto the device layout) and injected through
/// [startupCohortProvider].
///
/// A saved cohort always wins. Otherwise this is the first launch of 2.0.0 or
/// later, and it must run before `resolveStartupTheme`, which writes
/// `theme_id` on a fresh install too: any pref an earlier release wrote, or
/// the platform saying the app was updated, means [InstallCohort.upgrade]; a
/// fresh install is [InstallCohort.fresh]. Unknown counts as an upgrade, which
/// keeps the 1.x behaviour. The answer is saved, so it never changes later.
Future<InstallCohort> resolveInstallCohort({UpgradeProbe? isUpgrade}) async {
  final prefs = await SharedPreferences.getInstance();
  final saved = InstallCohort.parse(prefs.getString(kInstallCohortKey));
  if (saved != null) return saved;
  final upgraded = hasPrefsFromEarlierRelease(prefs) ||
      (await (isUpgrade ?? installWasUpdated)() ?? true);
  final cohort = upgraded ? InstallCohort.upgrade : InstallCohort.fresh;
  // This branch runs once per install, so only installs new to a release that
  // has the question get it.
  if (cohort == InstallCohort.fresh) {
    await prefs.setBool(kInstrumentQuestionDueKey, true);
  }
  await prefs.setString(kInstallCohortKey, cohort.param);
  return cohort;
}

/// The cohort [resolveInstallCohort] found in `main()`. Null outside the app
/// (tests, previews), in which case [LayoutNotifier] reads the saved one.
final startupCohortProvider = Provider<InstallCohort?>((_) => null);

class LayoutState {
  final TunerLayout layout;

  /// The one-time "try the new layout?" offer should show now: prefs have
  /// loaded, this install came from 1.x and hasn't seen it
  /// (`device_layout_offer_seen`).
  final bool offerDue;

  final InstallCohort cohort;

  const LayoutState({
    this.layout = TunerLayout.classic,
    this.offerDue = false,
    this.cohort = InstallCohort.upgrade,
  });

  bool get isDevice => layout == TunerLayout.device;

  /// Settings shows the layout picker: only to installs that came from 1.x,
  /// who knew the classic layout. A new install only ever sees the device one.
  bool get canPickLayout => cohort == InstallCohort.upgrade;

  LayoutState copyWith({
    TunerLayout? layout,
    bool? offerDue,
    InstallCohort? cohort,
  }) =>
      LayoutState(
        layout: layout ?? this.layout,
        offerDue: offerDue ?? this.offerDue,
        cohort: cohort ?? this.cohort,
      );
}

final layoutProvider =
    NotifierProvider<LayoutNotifier, LayoutState>(LayoutNotifier.new);

/// The layout choice (`ui_device_layout`, saved only when the user picks one)
/// and the one-time offer of the device layout, shown once to installs that
/// came from 1.x. New installs ([InstallCohort.fresh]) start in the device
/// layout and get neither the offer nor the picker.
class LayoutNotifier extends Notifier<LayoutState> {
  static const kDeviceLayoutKey = 'ui_device_layout';
  static const kOfferSeenKey = 'device_layout_offer_seen';

  /// Off under `flutter test` (see test/flutter_test_config.dart) so screen
  /// tests aren't covered by the dialog; the offer's own tests turn it on.
  @visibleForTesting
  static bool offerEnabled = true;

  SharedPreferences? _prefs;
  Future<void>? _loading;

  @override
  LayoutState build() {
    final cohort = ref.read(startupCohortProvider);
    _loading = _load(cohort);
    // A new install opens straight onto the device layout: it has no saved
    // layout to wait for (no picker to save one).
    return cohort == InstallCohort.fresh
        ? const LayoutState(
            layout: TunerLayout.device, cohort: InstallCohort.fresh)
        : const LayoutState();
  }

  Future<void> _load(InstallCohort? startupCohort) async {
    try {
      _prefs = await SharedPreferences.getInstance();
      final cohort = startupCohort ??
          InstallCohort.parse(_prefs!.getString(kInstallCohortKey)) ??
          InstallCohort.upgrade;
      final fresh = cohort == InstallCohort.fresh;
      final device = _prefs!.getBool(kDeviceLayoutKey) ?? fresh;
      final seen = _prefs!.getBool(kOfferSeenKey) ?? false;
      if (!ref.mounted) return;
      state = state.copyWith(
        layout: device ? TunerLayout.device : TunerLayout.classic,
        offerDue: offerEnabled && !seen && !fresh,
        cohort: cohort,
      );
    } catch (e) {
      debugPrint('LayoutNotifier: failed to load prefs: $e');
    }
  }

  /// Completes once the saved layout and offer are in; until then the state
  /// is only a placeholder.
  Future<void> get ready => _loading ?? Future.value();

  /// Sets the `layout` and `install_cohort` user properties. `TunerScreen`
  /// calls it when the app opens and when it comes back to the foreground, so
  /// both are known for everyone who opens Harpie, not only for those who tune.
  Future<void> reportInUse() async {
    await ready;
    if (!ref.mounted) return;
    final analytics = AnalyticsService.instance;
    final LayoutState(:layout, :cohort) = state;
    await analytics.setUserProperty('layout', layout.name);
    await analytics.setUserProperty('install_cohort', cohort.param);
  }

  /// Applies [layout] and saves it. A real change logs `layout_changed`
  /// (`layout`: the one picked; `source`: offer, settings or switch_back)
  /// and updates the `layout` user property, which is also set at app
  /// open ([reportInUse]) and at every tuning start.
  Future<void> setLayout(
    TunerLayout layout, {
    LayoutChangeSource source = LayoutChangeSource.settings,
  }) async {
    final changed = state.layout != layout;
    state = state.copyWith(layout: layout);
    if (changed) {
      unawaited(AnalyticsService.instance.log('layout_changed', {
        'layout': layout.name,
        'source': source.param,
      }));
      unawaited(AnalyticsService.instance.setUserProperty('layout', layout.name));
    }
    try {
      _prefs ??= await SharedPreferences.getInstance();
      await _prefs!.setBool(kDeviceLayoutKey, layout == TunerLayout.device);
    } catch (e) {
      debugPrint('LayoutNotifier: failed to save layout: $e');
    }
  }

  /// Marks the offer seen, so it never shows again, whatever the answer.
  Future<void> markOfferSeen() async {
    state = state.copyWith(offerDue: false);
    try {
      _prefs ??= await SharedPreferences.getInstance();
      await _prefs!.setBool(kOfferSeenKey, true);
    } catch (e) {
      debugPrint('LayoutNotifier: failed to save offer seen: $e');
    }
  }
}
