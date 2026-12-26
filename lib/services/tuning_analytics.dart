import 'dart:math';

import '../models/harp_type.dart';
import '../providers/tuner_provider.dart';
import '../utils/music_utils.dart';
import 'analytics_service.dart';

/// Turns [TunerState] transitions into analytics events. Fed from the
/// `ref.listen<TunerState>` in `TunerScreen`; holds no Flutter state, so it
/// can be unit-tested with a recording sink and a fake clock.
///
/// Events (all parameters are enums or small integers):
/// - `tuning_start` {mode, harp, start}. start: `tap`, or `auto` when listening
///   began by itself (the app was opened).
/// - `tuning_end`   {mode, harp, outcome, duration_s, strings_in_tune,
///   mode_switches}. `mode` is `mixed` when both modes were used; for usage
///   per mode, count `tuning_mode`.
///   outcome: `in_tune` (some string got within ±[inTuneCents]), `heard`
///   (a pitch, never in tune), `silent` (no pitch, ≥ 3 s), `short` (no pitch,
///   under 3 s — mostly accidental taps).
/// - `tuning_mode`  {mode: auto | reference, harp, outcome, duration_s} — one
///   per mode used in the session, sent with `tuning_end`; outcome and
///   duration cover only the time in that mode. So a session that used both
///   modes counts once for each, and never as `mixed`.
/// - `mode_switch`  {to, harp} — each mode change during a session.
/// - `first_pitch`, `first_in_tune` — once per install (activation funnel).
/// - `mic_denied`, `reference_tone` {harp}.
/// User properties: `harp` (lever / pedal / none), `lever_strings`.
///
/// A session also ends when the app leaves the foreground ([suspend]), since
/// people often finish tuning by closing the app with the mic still on; if
/// the app comes back still listening, [resume] starts a new session. So
/// every `tuning_start` gets its `tuning_end`, and background time is never
/// counted as tuning.
///
/// Listening that began by itself ([TunerState.autoStarted]) counts as a
/// session only from the first pitch heard: opening the app is not tuning, and
/// silent ones would drag the in-tune share down.
class TuningAnalytics {
  TuningAnalytics({AnalyticsService? analytics, DateTime Function()? clock})
      : _analytics = analytics ?? AnalyticsService.instance,
        _clock = clock ?? DateTime.now;

  /// Same window as the gauge's green zone (`_kInTuneCents` in tuner_gauge).
  static const inTuneCents = MusicUtils.inTuneCents;
  static const _shortSession = Duration(seconds: 3);

  final AnalyticsService _analytics;
  final DateTime Function() _clock;

  DateTime? _start;
  bool _heard = false;
  bool _inTune = false;
  final Set<int> _midisInTune = {};
  final Set<TunerMode> _modes = {};
  HarpType? _harp;
  TunerMode? _mode;
  DateTime? _modeSince;
  final Map<TunerMode, _ModeStats> _perMode = {};
  int _switches = 0;

  static String modeName(TunerMode m) =>
      m == TunerMode.auto ? 'auto' : 'reference';

  static String _outcome({required bool inTune, required bool heard, required Duration time}) =>
      inTune
          ? 'in_tune'
          : heard
              ? 'heard'
              : time < _shortSession
                  ? 'short'
                  : 'silent';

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

    if (!wasListening && next.isListening && !next.autoStarted) _begin(next);
    if (next.isListening &&
        next.autoStarted &&
        _start == null &&
        (next.detectedHz ?? 0) > 0) {
      _begin(next);
    }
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
  /// still listening and none is running (one that began by itself waits for
  /// a pitch, see above).
  void resume(TunerState s) {
    if (s.isListening && !s.autoStarted && _start == null) _begin(s);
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
    _mode = s.tunerMode;
    _modeSince = _start;
    _perMode
      ..clear()
      ..[s.tunerMode] = _ModeStats();
    _switches = 0;
    _analytics.log('tuning_start', {
      'mode': _modeName,
      'harp': harpName(_harp),
      'start': s.autoStarted ? 'auto' : 'tap',
    });
  }

  /// Adds the time since the current mode started to that mode's total.
  void _closeMode(DateTime now) {
    final mode = _mode, since = _modeSince;
    if (mode == null || since == null) return;
    _perMode[mode]!.time += now.difference(since);
    _modeSince = now;
  }

  void _sample(TunerState s) {
    _modes.add(s.tunerMode);
    _harp = s.selectedHarp;
    if (s.tunerMode != _mode) {
      _closeMode(_clock());
      _mode = s.tunerMode;
      _perMode.putIfAbsent(s.tunerMode, _ModeStats.new);
      _switches++;
      _analytics.log('mode_switch', {'to': modeName(s.tunerMode), 'harp': harpName(_harp)});
    }
    final stats = _perMode[s.tunerMode]!;
    final hz = s.detectedHz;
    if (hz == null || hz <= 0) return;
    stats.heard = true;
    if (!_heard) {
      _heard = true;
      _analytics.logOnce('first_pitch');
    }
    final cents = s.cents;
    if (cents != null && !s.isStale && cents.abs() <= inTuneCents) {
      stats.inTune = true;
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
    final now = _clock();
    _closeMode(now);
    _mode = null;
    _modeSince = null;
    final duration = now.difference(start);
    final harp = harpName(_harp);
    for (final MapEntry(key: mode, value: m) in _perMode.entries) {
      _analytics.log('tuning_mode', {
        'mode': modeName(mode),
        'harp': harp,
        'outcome': _outcome(inTune: m.inTune, heard: m.heard, time: m.time),
        'duration_s': m.time.inSeconds,
      });
    }
    _analytics.log('tuning_end', {
      'mode': _modeName,
      'harp': harp,
      'outcome': _outcome(inTune: _inTune, heard: _heard, time: duration),
      'duration_s': duration.inSeconds,
      'strings_in_tune': _midisInTune.length,
      'mode_switches': _switches,
    });
  }
}

/// Time and results for one mode within a tuning session.
class _ModeStats {
  Duration time = Duration.zero;
  bool heard = false;
  bool inTune = false;
}
