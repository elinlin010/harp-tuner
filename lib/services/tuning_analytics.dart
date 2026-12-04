import 'dart:math';

import '../models/harp_type.dart';
import '../providers/tuner_provider.dart';
import 'analytics_service.dart';

/// Turns [TunerState] transitions into analytics events. Fed from the
/// `ref.listen<TunerState>` in `TunerScreen`; holds no Flutter state, so it
/// can be unit-tested with a recording sink and a fake clock.
///
/// Events (all parameters are enums or small integers):
/// - `tuning_start` {mode, harp}
/// - `tuning_end`   {mode, harp, outcome, duration_s, strings_in_tune}
///   outcome: `in_tune` (some string got within ±[inTuneCents]), `heard`
///   (a pitch, never in tune), `silent` (no pitch, ≥ 3 s), `short` (no pitch,
///   under 3 s — mostly accidental taps).
/// - `first_pitch`, `first_in_tune` — once per install (activation funnel).
/// - `mic_denied`, `reference_tone` {harp}.
/// User properties: `harp` (lever / pedal / none), `lever_strings`.
///
/// A session also ends when the app leaves the foreground ([suspend]), since
/// people often finish tuning by closing the app with the mic still on; if
/// the app comes back still listening, [resume] starts a new session. So
/// every `tuning_start` gets its `tuning_end`, and background time is never
/// counted as tuning.
class TuningAnalytics {
  TuningAnalytics({AnalyticsService? analytics, DateTime Function()? clock})
      : _analytics = analytics ?? AnalyticsService.instance,
        _clock = clock ?? DateTime.now;

  /// Same window as the gauge's green zone (`_kInTuneCents` in tuner_gauge).
  static const inTuneCents = 15.0;
  static const _shortSession = Duration(seconds: 3);

  final AnalyticsService _analytics;
  final DateTime Function() _clock;

  DateTime? _start;
  bool _heard = false;
  bool _inTune = false;
  final Set<int> _midisInTune = {};
  final Set<TunerMode> _modes = {};
  HarpType? _harp;

  static String harpName(HarpType? h) => switch (h) {
        HarpType.leverHarp => 'lever',
        HarpType.pedalHarp => 'pedal',
        null => 'none',
      };

  String get _modeName {
    if (_modes.length > 1) return 'mixed';
    return _modes.isEmpty || _modes.first == TunerMode.auto ? 'auto' : 'reference';
  }

  void observe(TunerState? prev, TunerState next) {
    final wasListening = prev?.isListening ?? false;

    if (prev == null ||
        prev.selectedHarp != next.selectedHarp ||
        prev.leverStringCount != next.leverStringCount) {
      _analytics.setUserProperty('harp', harpName(next.selectedHarp));
      _analytics.setUserProperty('lever_strings',
          next.selectedHarp == HarpType.leverHarp ? '${next.leverStringCount}' : null);
    }

    if (!wasListening && next.isListening) _begin(next);
    if (next.isListening && _start != null) _sample(next);
    if (wasListening && !next.isListening) _end();

    if (!(prev?.permissionDenied ?? false) && next.permissionDenied) {
      _analytics.log('mic_denied');
    }
    if (!(prev?.isPlayingTone ?? false) && next.isPlayingTone) {
      _analytics.log('reference_tone', {'harp': harpName(next.selectedHarp)});
    }
  }

  /// The app left the foreground: ends the running session, if any.
  void suspend() => _end();

  /// The app is back in the foreground: starts a session if the tuner is
  /// still listening and none is running.
  void resume(TunerState s) {
    if (s.isListening && _start == null) _begin(s);
  }

  void _begin(TunerState s) {
    _start = _clock();
    _heard = false;
    _inTune = false;
    _midisInTune.clear();
    _modes
      ..clear()
      ..add(s.tunerMode);
    _harp = s.selectedHarp;
    _analytics.log('tuning_start', {'mode': _modeName, 'harp': harpName(_harp)});
  }

  void _sample(TunerState s) {
    _modes.add(s.tunerMode);
    _harp = s.selectedHarp;
    final hz = s.detectedHz;
    if (hz == null || hz <= 0) return;
    if (!_heard) {
      _heard = true;
      _analytics.logOnce('first_pitch');
    }
    final cents = s.cents;
    if (cents != null && !s.isStale && cents.abs() <= inTuneCents) {
      if (!_inTune) {
        _inTune = true;
        _analytics.logOnce('first_in_tune');
      }
      _midisInTune.add((69 + 12 * log(hz / s.a4Hz) / ln2).round());
    }
  }

  void _end() {
    final start = _start;
    if (start == null) return;
    _start = null;
    final duration = _clock().difference(start);
    final outcome = _inTune
        ? 'in_tune'
        : _heard
            ? 'heard'
            : duration < _shortSession
                ? 'short'
                : 'silent';
    _analytics.log('tuning_end', {
      'mode': _modeName,
      'harp': harpName(_harp),
      'outcome': outcome,
      'duration_s': duration.inSeconds,
      'strings_in_tune': _midisInTune.length,
    });
  }
}
