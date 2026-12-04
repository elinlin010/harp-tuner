import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../services/analytics_service.dart';

/// Which tuner screen to draw: the classic gauge card, or the device layout
/// (Harpie as a handheld tuner).
enum TunerLayout { classic, device }

/// Where a layout change came from, for the `layout_changed` event.
enum LayoutChangeSource { offer, settings }

class LayoutState {
  final TunerLayout layout;

  /// The one-time "try the new layout?" offer should show now: prefs have
  /// loaded and this install hasn't seen it (`device_layout_offer_seen`).
  final bool offerDue;

  const LayoutState({this.layout = TunerLayout.classic, this.offerDue = false});

  bool get isDevice => layout == TunerLayout.device;

  LayoutState copyWith({TunerLayout? layout, bool? offerDue}) => LayoutState(
        layout: layout ?? this.layout,
        offerDue: offerDue ?? this.offerDue,
      );
}

final layoutProvider =
    NotifierProvider<LayoutNotifier, LayoutState>(LayoutNotifier.new);

/// The layout choice (`ui_device_layout`, saved only when the user picks one)
/// and the one-time offer of the device layout, shown once per install, new
/// or updated.
class LayoutNotifier extends Notifier<LayoutState> {
  static const kDeviceLayoutKey = 'ui_device_layout';
  static const kOfferSeenKey = 'device_layout_offer_seen';

  /// Off under `flutter test` (see test/flutter_test_config.dart) so screen
  /// tests aren't covered by the dialog; the offer's own tests turn it on.
  @visibleForTesting
  static bool offerEnabled = true;

  /// Release 1.5.3 ships without the device layout: no Settings switch, no
  /// offer, always the classic look, whatever is saved. On under `flutter
  /// test` (test/flutter_test_config.dart) so the layout's tests still run.
  static bool deviceLayoutEnabled = false;

  SharedPreferences? _prefs;

  @override
  LayoutState build() {
    _load();
    return const LayoutState();
  }

  Future<void> _load() async {
    try {
      _prefs = await SharedPreferences.getInstance();
      final device = _prefs!.getBool(kDeviceLayoutKey) ?? false;
      final seen = _prefs!.getBool(kOfferSeenKey) ?? false;
      if (!ref.mounted) return;
      state = state.copyWith(
        layout: deviceLayoutEnabled && device
            ? TunerLayout.device
            : TunerLayout.classic,
        offerDue: deviceLayoutEnabled && offerEnabled && !seen,
      );
    } catch (e) {
      debugPrint('LayoutNotifier: failed to load prefs: $e');
    }
  }

  /// Applies [layout] and saves it. A real change logs `layout_changed`
  /// (`layout`, `source`: offer or settings) and updates the `layout` user
  /// property.
  Future<void> setLayout(
    TunerLayout layout, {
    LayoutChangeSource source = LayoutChangeSource.settings,
  }) async {
    final changed = state.layout != layout;
    state = state.copyWith(layout: layout);
    if (changed) {
      unawaited(AnalyticsService.instance.log('layout_changed', {
        'layout': layout.name,
        'source': source.name,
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

  Future<void> toggleDeviceLayout() => setLayout(
      state.isDevice ? TunerLayout.classic : TunerLayout.device);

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
