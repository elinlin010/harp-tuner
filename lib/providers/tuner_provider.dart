import 'dart:async';
import 'dart:io' show Platform;
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/harp_presets.dart';
import '../models/harp_string_model.dart';
import '../models/harp_type.dart';
import '../services/analytics_service.dart';
import '../services/pitch_detection_service.dart';
import '../services/audio_output_service.dart';
import '../services/crash_reporting_service.dart';
import '../services/screen_wake_service.dart';
import '../services/tone_player_service.dart';
import '../utils/music_utils.dart';
import 'layout_provider.dart' show kInstrumentQuestionDueKey;

// ── Enums ─────────────────────────────────────────────────────────────────────

enum TunerMode { auto, reference }

/// Selects which platform-specific pitch corrector runs. iOS and Android ship
/// separate, independently-tuned detection algorithms (frozen to their
/// respective store versions) so tuning one platform can't regress the other.
enum DetectionAlgo { ios, android }

// ── Tuner state ───────────────────────────────────────────────────────────────

class TunerState {
  final bool isListening;
  final bool permissionDenied;
  final bool preferFlats;
  /// "Show scientific octave" with a harp selected: `true` = the gauge shows
  /// the chromatic / scientific octave ("A♭₄" for string 3A♭); `false`
  /// (default) = no octave number on the gauge ("A♭"); the string rail
  /// already names the string. Saved once the user changes it. With no
  /// instrument the gauge always shows the scientific octave.
  final bool showScientificOctave;
  final int a4Hz;
  final int leverStringCount;
  /// Top lever string as a [HarpPresets.leverPool] index; `null` = the
  /// default range for [leverStringCount] (see [HarpPresets.leverDefaultTopIndex]).
  final int? leverTopIndex;
  final HarpType? selectedHarp;
  final TunerMode tunerMode;
  final HarpStringModel? referenceString;
  final bool isPlayingTone;
  final double? cents;
  final double? detectedHz;
  final String? closestNoteName;
  /// Why the mic couldn't start; the banner tells the user what to do.
  final MicErrorKind? micError;
  final bool isStale;
  final bool showTuningReminder;
  /// "Share anonymous usage stats" (Firebase Analytics). Default on; saved
  /// only when the user toggles it (`tuner_share_usage_stats`).
  final bool shareUsageStats;
  /// The one-time "usage stats are on" notice should show now: Firebase
  /// Analytics is running, stats are on, and this install hasn't seen it
  /// (`tuner_usage_stats_notice_seen`). Never persisted itself.
  final bool usageStatsNoticeDue;

  /// The one-time "Select your instrument" question should show: a new
  /// install that hasn't set its instrument yet ([kInstrumentQuestionDueKey]).
  final bool instrumentQuestionDue;

  /// Settings › "Listen on open": the tuner starts listening by itself when
  /// the app opens ([TunerNotifier.listenOnOpen]).
  final bool listenOnOpen;

  /// The current listening began by itself, not with the Start key.
  final bool autoStarted;

  /// The one-time note that the tuner now starts by itself should show: it is
  /// doing so for the first time and the mic works.
  final bool listenOnOpenNoteDue;

  const TunerState({
    this.isListening = false,
    this.permissionDenied = false,
    this.preferFlats = false,
    this.showScientificOctave = false,
    this.a4Hz = 440,
    this.leverStringCount = HarpPresets.leverStringDefault,
    this.leverTopIndex,
    this.selectedHarp,
    this.tunerMode = TunerMode.auto,
    this.referenceString,
    this.isPlayingTone = false,
    this.cents,
    this.detectedHz,
    this.closestNoteName,
    this.micError,
    this.isStale = false,
    this.showTuningReminder = true,
    this.shareUsageStats = true,
    this.usageStatsNoticeDue = false,
    this.instrumentQuestionDue = false,
    this.listenOnOpen = true,
    this.autoStarted = false,
    this.listenOnOpenNoteDue = false,
  });

  TunerState copyWith({
    bool? isListening,
    bool? permissionDenied,
    bool? preferFlats,
    bool? showScientificOctave,
    int? a4Hz,
    int? leverStringCount,
    int? leverTopIndex,
    bool clearLeverTopIndex = false,
    HarpType? selectedHarp,
    bool clearSelectedHarp = false,
    TunerMode? tunerMode,
    HarpStringModel? referenceString,
    bool clearReferenceString = false,
    bool? isPlayingTone,
    bool? showTuningReminder,
    bool? shareUsageStats,
    bool? usageStatsNoticeDue,
    bool? instrumentQuestionDue,
    bool? listenOnOpen,
    bool? autoStarted,
    bool? listenOnOpenNoteDue,
    double? cents,
    double? detectedHz,
    String? closestNoteName,
    MicErrorKind? micError,
    bool? isStale,
    bool clearPitch = false,
    bool clearMicError = false,
  }) {
    return TunerState(
      isListening: isListening ?? this.isListening,
      permissionDenied: permissionDenied ?? this.permissionDenied,
      preferFlats: preferFlats ?? this.preferFlats,
      showScientificOctave: showScientificOctave ?? this.showScientificOctave,
      a4Hz: a4Hz ?? this.a4Hz,
      leverStringCount: leverStringCount ?? this.leverStringCount,
      leverTopIndex:
          clearLeverTopIndex ? null : (leverTopIndex ?? this.leverTopIndex),
      selectedHarp: clearSelectedHarp ? null : (selectedHarp ?? this.selectedHarp),
      tunerMode: tunerMode ?? this.tunerMode,
      referenceString: clearReferenceString ? null : (referenceString ?? this.referenceString),
      isPlayingTone: isPlayingTone ?? this.isPlayingTone,
      showTuningReminder: showTuningReminder ?? this.showTuningReminder,
      shareUsageStats: shareUsageStats ?? this.shareUsageStats,
      usageStatsNoticeDue: usageStatsNoticeDue ?? this.usageStatsNoticeDue,
      instrumentQuestionDue:
          instrumentQuestionDue ?? this.instrumentQuestionDue,
      listenOnOpen: listenOnOpen ?? this.listenOnOpen,
      autoStarted: autoStarted ?? this.autoStarted,
      listenOnOpenNoteDue: listenOnOpenNoteDue ?? this.listenOnOpenNoteDue,
      cents: clearPitch ? null : (cents ?? this.cents),
      detectedHz: clearPitch ? null : (detectedHz ?? this.detectedHz),
      closestNoteName:
          clearPitch ? null : (closestNoteName ?? this.closestNoteName),
      micError:
          (clearPitch || clearMicError) ? null : (micError ?? this.micError),
      isStale: clearPitch ? false : (isStale ?? this.isStale),
    );
  }
}

// ── Tuner notifier ────────────────────────────────────────────────────────────

class TunerNotifier extends Notifier<TunerState> {
  PitchDetectionService _service    = PitchDetectionService();
  TonePlayerService     _tonePlayer = TonePlayerService();
  ScreenWakeService     _screenWake = ScreenWakeService();
  AudioOutputService    _audioOutput = AudioOutputService();
  StreamSubscription<PitchResult?>? _pitchSub;

  /// Replaces the named services; anything omitted keeps its real
  /// implementation. Tests that only stub one service pass only that one.
  @visibleForTesting
  void injectServicesForTest({
    PitchDetectionService? pitchDetection,
    TonePlayerService? tonePlayer,
    ScreenWakeService? screenWake,
    AudioOutputService? audioOutput,
  }) {
    if (pitchDetection != null) _service = pitchDetection;
    if (tonePlayer != null) _tonePlayer = tonePlayer;
    if (screenWake != null) _screenWake = screenWake;
    if (audioOutput != null) _audioOutput = audioOutput;
  }
  SharedPreferences? _prefs;

  static const _historyLen      = 8;
  static const _stableNeeded    = 3;   // 3 stable frames to confirm a note
  static const _stableCents     = 25.0;
  // Challenge frames before switching note — differs by platform (see
  // _detectionAlgo). iOS uses the App Store v1.1.10 corrector (3); Android uses
  // the Play Store v1.1.11 corrector (2, tuned for slow-device note-skip).
  static const _challengeNeededIos     = 3;
  static const _challengeNeededAndroid = 2;
  // iOS: consecutive agreeing octave-off frames (~230 ms) before the held
  // octave gives way. Longer than an attack-overtone flash (2–3 frames).
  static const _kOctaveSwitchFrames = 5;
  // iOS: below this the fundamental is weak and YIN can sit on the 2nd
  // harmonic for the whole note, so an upward octave run is never trusted.
  static const _kOctaveUpMinHz = 130.0;
  // iOS: consecutive agreeing overtone frames (see _overtoneIos) before they
  // count as a new note. Same length as the octave run.
  static const _kOvertoneSwitchFrames = 5;
  // iOS: how close a reading must sit to an overtone of the held note. An
  // equal-tempered twelfth is 2¢ off ×3 and a major 17th is 14¢ off ×5.
  static const _kOvertoneCents = 35.0;
  static const _kStaleFrames    = 15;  // ~1.4s silence → dim display
  static const _kHoldFrames     = 22;  // ~2.0s silence → clear display

  static const _kA4HzKey              = 'tuner_a4_hz';
  static const _kPreferFlatsKey       = 'tuner_prefer_flats';
  // "Show scientific octave". Replaces 'tuner_chromatic_octave' from 1.5.1
  // TestFlight builds (a different setting), which is ignored.
  static const _kShowScientificOctaveKey = 'tuner_show_scientific_octave';
  static const _kHarpTypeKey          = 'tuner_harp_type';
  // Stored under _kHarpTypeKey when the user picks "None". A missing key
  // means first launch (→ lever harp), so "None" must be stored explicitly.
  static const _kHarpTypeNone         = 'none';
  static const _kLeverStringCountKey  = 'tuner_lever_string_count';
  static const _kLeverTopIndexKey     = 'tuner_lever_top_index';
  static const _kLeverRangeMigratedKey = 'tuner_lever_range_migrated';
  static const _kShowTuningReminderKey = 'tuner_show_tuning_reminder';
  static const _kShareUsageStatsKey   = 'tuner_share_usage_stats';
  static const _kUsageStatsNoticeSeenKey = 'tuner_usage_stats_notice_seen';
  static const _kListenOnOpenKey = 'tuner_listen_on_open';
  static const _kListenOnOpenNoteSeenKey = 'tuner_listen_on_open_note_seen';
  // Set the first time a string is in tune: only people who know the tuner
  // get listening that starts by itself.
  static const _kHasTunedKey = 'tuner_has_tuned';
  // The same moment, kept since 1.5.2 for the first_in_tune event. Lets
  // people who updated have it from their next open.
  static const _kFirstInTuneLoggedKey = 'analytics_once_first_in_tune';
  static const _kA4HzMin = 430;
  static const _kA4HzMax = 450;
  static const _kLeverStringMin = HarpPresets.leverStringMin;
  static const _kLeverStringMax = HarpPresets.leverStringMax;

  final _freqHistory = <double>[];
  int _silenceCount = 0;
  String? _confirmedNote;
  String? _challengeNote;
  int _challengeCount = 0;

  // iOS corrector only: last far (>150¢ from median, non-octave) frame,
  // held pending. A genuine note change must show two consecutive agreeing
  // far frames before the history is flushed; a lone outlier is dropped.
  double? _pendingFarHz;

  // iOS corrector only: the current run of consecutive raw frames that sit an
  // exact octave off the history median. A short run is the string's own
  // octave overtone (it flashes for a frame or two on the attack) and is
  // folded back into the held octave. A run of _kOctaveSwitchFrames means
  // the octave really changed (G4 → G5 plucked while G4 still rings, or a
  // note first acquired on its attack overtone), so the history re-anchors.
  final _octaveRun = <double>[];

  // iOS corrector only: the current run of consecutive raw frames that sit on
  // an overtone of the held note (×3, ×5 …; see _overtoneIos). On the bass
  // strings YIN often reports the 3rd or 5th harmonic for a frame or two —
  // D → A, E♭ → G — and two such frames used to pass as a genuine note change.
  // They are dropped unless _kOvertoneSwitchFrames of them agree in a row
  // (e.g. A3 really plucked while D2 still rings).
  final _overtoneRun = <double>[];

  // Which platform's detection corrector to run. iOS and Android ship different,
  // independently-tuned pitch correctors (the algorithms diverged when Android's
  // slow-device fixes degraded iOS, so they are now kept separate — see
  // _onPitchResultIos / _onPitchResultAndroid). Defaults from the host platform;
  // dart:io Platform is neither iOS nor Android under `flutter test`, so it
  // falls back to the Android corrector there and tests override per-case.
  DetectionAlgo _detectionAlgo =
      Platform.isIOS ? DetectionAlgo.ios : DetectionAlgo.android;

  @visibleForTesting
  void setDetectionAlgoForTest(DetectionAlgo algo) => _detectionAlgo = algo;

  // On Android, AudioRecord and AudioTrack/MediaPlayer conflict for audio
  // routing: while the mic is active, speaker output is routed to the earpiece.
  // We pause the mic during reference tone playback and restart it after.
  Timer? _micRestartTimer;

  // Counts string taps, so a restart timer that already fired can tell a
  // newer tap started while it awaited the tone's fade-out.
  int _toneTap = 0;

  // Mic suppression: ignore pitch results briefly after restarting the mic so
  // the speaker bleed doesn't confuse the pitch detector.
  DateTime? _suppressUntil;

  // True while startListening() awaits the permission round-trip.
  bool _startInFlight = false;

  // Changes with every start and stop, so a start that nobody asked for can
  // tell, after its platform calls, that the user pressed the key meanwhile.
  int _listenRequests = 0;

  // The mic is starting without a tap (app opened or back in front). If it
  // can't, the tuner goes back to idle without the mic alert, which would
  // greet people with a problem they didn't run into. Off from the first mic
  // frame on: later failures are shown as usual.
  bool _quietStart = false;

  // False while the app is off the screen (pauseForBackground).
  bool _inFront = true;

  // Listening that began by itself stops after this long without a pitch, so
  // an app left open doesn't keep the mic and the screen on.
  static const autoStopAfter = Duration(minutes: 2);
  Timer? _autoStopTimer;

  bool _hasTuned = false;
  // Until the prefs are in, assume seen: never show the note twice.
  bool _listenOnOpenNoteSeen = true;
  Future<void>? _loading;

  bool _disposed = false;

  @override
  TunerState build() {
    ref.onDispose(() {
      _disposed = true;
      _micRestartTimer?.cancel();
      _autoStopTimer?.cancel();
      _pitchSub?.cancel();
      _service.dispose();
      _tonePlayer.dispose();
      unawaited(_screenWake.disable());
    });
    _loading = _loadPrefs();
    return const TunerState();
  }

  /// Spawn the pitch-detection isolate ahead of the first [startListening] so
  /// tapping the mic button detects the first note without the ~260 ms cold
  /// spawn. Call when the tuner screen mounts. No-op if already warm.
  void prewarmDetector() => _service.prewarm();

  Future<void> _loadPrefs() async {
    try {
      _prefs = await SharedPreferences.getInstance();
      final savedA4             = _prefs!.getInt(_kA4HzKey);
      final savedFlats          = _prefs!.getBool(_kPreferFlatsKey);
      final savedScientific     = _prefs!.getBool(_kShowScientificOctaveKey);
      final savedHarpType       = _prefs!.getString(_kHarpTypeKey);
      final savedLeverCount     = _prefs!.getInt(_kLeverStringCountKey);
      var savedLeverTop         = _prefs!.getInt(_kLeverTopIndexKey);
      final savedShowReminder   = _prefs!.getBool(_kShowTuningReminderKey);
      final savedShareUsage     = _prefs!.getBool(_kShareUsageStatsKey);

      _hasTuned = _hasTuned ||
          (_prefs!.getBool(_kHasTunedKey) ?? false) ||
          (_prefs!.getBool(_kFirstInTuneLoggedKey) ?? false);
      _listenOnOpenNoteSeen =
          _prefs!.getBool(_kListenOnOpenNoteSeenKey) ?? false;

      HarpType? harpType = HarpType.leverHarp; // default on first launch
      if (savedHarpType == _kHarpTypeNone) {
        harpType = null;
      } else if (savedHarpType != null) {
        try {
          harpType = HarpType.values.firstWhere((e) => e.name == savedHarpType);
        } catch (_) {}
      }

      state = state.copyWith(
        a4Hz: savedA4 != null ? savedA4.clamp(_kA4HzMin, _kA4HzMax) : state.a4Hz,
        preferFlats: savedFlats ?? state.preferFlats,
        showScientificOctave: savedScientific ?? state.showScientificOctave,
        selectedHarp: harpType,
        clearSelectedHarp: harpType == null,
        showTuningReminder: savedShowReminder ?? state.showTuningReminder,
        listenOnOpen: _prefs!.getBool(_kListenOnOpenKey) ?? state.listenOnOpen,
        shareUsageStats: savedShareUsage ?? state.shareUsageStats,
        leverStringCount: savedLeverCount != null
            ? savedLeverCount.clamp(_kLeverStringMin, _kLeverStringMax)
            : state.leverStringCount,
      );
      // The native SDK also persists this; re-applying keeps the two in step.
      if (savedShareUsage != null) {
        unawaited(AnalyticsService.instance.setEnabled(savedShareUsage));
      }
      // Shown once per install, new or updated: stats are new in this
      // version for everyone. Not when they're already off (a tester who
      // switched them off) or when this build has no Firebase.
      if (_prefs!.getBool(_kUsageStatsNoticeSeenKey) != true &&
          state.shareUsageStats &&
          AnalyticsService.instance.isAvailable) {
        state = state.copyWith(usageStatsNoticeDue: true);
      }
      // After the usage stats flag: the screen shows that notice first.
      if (_prefs!.getBool(kInstrumentQuestionDueKey) == true) {
        state = state.copyWith(instrumentQuestionDue: true);
      }
      if (_prefs!.getBool(_kLeverRangeMigratedKey) != true) {
        // Installs from before the lever range setting laid 23 strings out
        // as 4D–1E♭ (E♭7 on top). Keep that for them as a picked range
        // rather than moving them to the new 4G–1A♭ default.
        if (savedLeverCount == 23 && savedLeverTop == null) {
          savedLeverTop = HarpPresets.leverPool.length - 1;
          await _prefs!.setInt(_kLeverTopIndexKey, savedLeverTop);
        }
        await _prefs!.setBool(_kLeverRangeMigratedKey, true);
      }
      if (savedLeverTop != null) {
        final (count, top) =
            HarpPresets.leverRange(state.leverStringCount, savedLeverTop);
        state = state.copyWith(leverStringCount: count, leverTopIndex: top);
      }
    } catch (e) {
      debugPrint('TunerNotifier: failed to load prefs: $e');
    }
  }

  // ── Listening ──────────────────────────────────────────────────────────────

  Future<void> startListening() async {
    if (state.isListening || _startInFlight) return;
    _listenRequests++;

    // The permission check always costs a platform round-trip, even when
    // already granted. Without this guard a second tap during that gap passes
    // the isListening check too, and its continuation can re-arm the mic and
    // the wakelock after the user has since pressed stop.
    _startInFlight = true;
    final bool granted;
    try {
      granted = await _service.requestPermission();
    } finally {
      _startInFlight = false;
    }
    if (!granted) {
      state = state.copyWith(permissionDenied: true);
      return;
    }

    _beginListening(auto: false);
  }

  void _beginListening({required bool auto}) {
    // clearPitch also clears micError.
    state = state.copyWith(
      isListening: true,
      autoStarted: auto,
      permissionDenied: false,
      clearPitch: true,
    );
    _quietStart = auto;
    _armAutoStop();
    unawaited(_screenWake.enable());
    _attachMicSubscription();
  }

  /// Starts listening because the app was opened, for people who have tuned a
  /// string before and have the setting on. Does nothing when the start could
  /// bother them: no mic permission yet (never asks), another app playing
  /// (the mic would stop it on iOS), the user already pressed Start or Stop,
  /// or [stillWanted] says no once the checks are done.
  Future<void> listenOnOpen({required bool Function() stillWanted}) async {
    final request = _listenRequests;
    await _loading;
    if (_disposed || !state.listenOnOpen || !_hasTuned) return;
    if (!await _mayStartUnasked()) return;
    if (_disposed ||
        state.isListening ||
        request != _listenRequests ||
        !_inFront ||
        !stillWanted()) {
      return;
    }
    _beginListening(auto: true);
  }

  Future<bool> _mayStartUnasked() async {
    try {
      if (!await _service.checkPermission()) return false;
    } catch (e) {
      debugPrint('TunerNotifier: could not check mic permission: $e');
      return false;
    }
    return !await _audioOutput.isOtherAudioPlaying();
  }

  /// The app left the screen: lets go of the microphone and the screen, but
  /// stays "listening", so [resumeFromBackground] picks up where it was.
  void pauseForBackground() {
    _inFront = false;
    if (!state.isListening) return;
    _releaseMic();
    state = state.copyWith(clearPitch: true);
  }

  /// The app is back in front: takes the microphone again if the tuner was
  /// listening, or goes back to idle when that isn't possible or would stop
  /// another app's music.
  Future<void> resumeFromBackground() async {
    // `resumed` also follows a mere loss of focus (notification shade), where
    // the mic was never let go of. On Android it may be off for a playing
    // string, whose own sound would count as another app's below.
    if (_inFront) return;
    _inFront = true;
    if (!state.isListening || _pitchSub != null) return;
    final request = _listenRequests;
    final allowed = await _mayStartUnasked();
    if (_disposed ||
        request != _listenRequests ||
        !state.isListening ||
        _pitchSub != null ||
        !_inFront) {
      return;
    }
    if (!allowed) {
      stopListening();
      return;
    }
    _quietStart = true;
    _armAutoStop();
    unawaited(_screenWake.enable());
    // Android: a string tapped meanwhile is playing; its timer takes the mic
    // back once the tone is over.
    if (!Platform.isIOS && _micRestartTimer != null) return;
    _attachMicSubscription();
  }

  void _armAutoStop() {
    _autoStopTimer?.cancel();
    _autoStopTimer = state.isListening && state.autoStarted
        ? Timer(autoStopAfter, stopListening)
        : null;
  }

  // Every frame from the mic, with a pitch or without.
  void _onMicFrame(PitchResult? result) {
    _quietStart = false;
    if (result != null) _armAutoStop();
    if (state.autoStarted &&
        !_listenOnOpenNoteSeen &&
        !state.listenOnOpenNoteDue) {
      state = state.copyWith(listenOnOpenNoteDue: true);
    }
    _onPitchResult(result);
    final cents = state.cents;
    if (!_hasTuned &&
        cents != null &&
        !state.isStale &&
        cents.abs() <= MusicUtils.inTuneCents) {
      _hasTuned = true;
      unawaited(_saveFlag(_kHasTunedKey));
    }
  }

  Future<void> _saveFlag(String key, [bool value = true]) async {
    try {
      _prefs ??= await SharedPreferences.getInstance();
      await _prefs!.setBool(key, value);
    } catch (e) {
      debugPrint('TunerNotifier: failed to save $key: $e');
    }
  }

  /// The next automatic start will bring up the one-time note about it.
  bool get listenOnOpenNotePending => !_listenOnOpenNoteSeen;

  /// The note is showing: never again, whatever the user does with it.
  Future<void> markListenOnOpenNoteSeen() async {
    _listenOnOpenNoteSeen = true;
    state = state.copyWith(listenOnOpenNoteDue: false);
    await _saveFlag(_kListenOnOpenNoteSeenKey);
  }

  /// Applies from the next time the app opens; what is running now stays.
  Future<void> toggleListenOnOpen() async {
    final on = !state.listenOnOpen;
    state = state.copyWith(listenOnOpen: on);
    unawaited(AnalyticsService.instance
        .log('listen_on_open_changed', {'to': on ? 'on' : 'off'}));
    await _saveFlag(_kListenOnOpenKey, on);
  }

  void _attachMicSubscription() {
    if (_pitchSub != null) return; // already subscribed — don't create a second one
    // Left the screen meanwhile (a permission question, a tapped string's
    // tone): resumeFromBackground takes the mic.
    if (!_inFront) return;
    _pitchSub = _service.start().listen(
      _onMicFrame,
      onError: (e) async {
        final quiet = _quietStart;
        stopListening();
        if (quiet) return;
        if (e is PitchServiceError && e.isPermissionError) {
          state = state.copyWith(permissionDenied: true);
        } else if (e is PitchServiceError) {
          state = state.copyWith(micError: e.kind);
        } else {
          final granted = await _service.checkPermission();
          if (!granted) {
            state = state.copyWith(permissionDenied: true);
          }
        }
      },
      cancelOnError: false,
    );
  }

  /// The user closed the mic alert: forget the problem, so the next failed
  /// start is a new one.
  void clearMicProblem() =>
      state = state.copyWith(permissionDenied: false, clearMicError: true);

  void stopListening() {
    _listenRequests++;
    _releaseMic();
    state = state.copyWith(
        isListening: false, autoStarted: false, clearPitch: true);
  }

  void _releaseMic() {
    _autoStopTimer?.cancel();
    _autoStopTimer = null;
    _micRestartTimer?.cancel();
    _micRestartTimer = null;
    // On iOS, the restart timer fades the tone out; cancelling the
    // timer above means the tone must be stopped explicitly here too.
    if (Platform.isIOS) _tonePlayer.stop();
    _pitchSub?.cancel();
    _pitchSub = null;
    _service.stop();
    unawaited(_screenWake.disable());
    _freqHistory.clear();
    _silenceCount = 0;
    _confirmedNote = null;
    _challengeNote = null;
    _challengeCount = 0;
    _pendingFarHz = null;
    _octaveRun.clear();
    _overtoneRun.clear();
  }

  /// Re-asserts the screen wakelock if a tuning session is still active.
  ///
  /// iOS's `isIdleTimerDisabled` is a process-global property that the plugin
  /// sets once and never re-applies, so an interruption (a call, a lock) can
  /// leave a live session without its wakelock. Android's window flag survives
  /// on its own; the call is idempotent on both, so re-asserting is free.
  void reassertScreenWake() {
    if (state.isListening) unawaited(_screenWake.enable());
  }

  void toggleListening() {
    if (state.isListening) {
      stopListening();
    } else {
      startListening();
    }
  }

  // ── Tone precomputation ────────────────────────────────────────────────────

  void _precomputeHarpTones(HarpType harp) {
    final strings = HarpPresets.stringsFor(harp,
        leverStringCount: state.leverStringCount,
        leverTopIndex: state.leverTopIndex);
    final freqs = strings.map((s) => s.frequencyAt(state.a4Hz.toDouble())).toList();
    _tonePlayer.precompute(freqs);
  }

  // ── Mode switching ─────────────────────────────────────────────────────────

  Future<void> setTunerMode(TunerMode mode) async {
    if (mode == state.tunerMode) return;
    if (mode == TunerMode.auto) {
      // Leaving reference mode: stop any playing tone and wipe reference state.
      // Also clear _suppressUntil so auto-mode detection isn't silently deaf
      // if the user switches mid-suppression (e.g. during iOS tone playback).
      _suppressUntil = null;
      try {
        await _tonePlayer.stop();
      } catch (e) {
        debugPrint('TunerNotifier: failed to stop tone on mode switch: $e');
      }
      state = state.copyWith(
        tunerMode: TunerMode.auto,
        clearReferenceString: true,
        isPlayingTone: false,
        clearPitch: true,
      );
    } else {
      // Start with no string pinned: a tone played in auto mode (the device
      // layout's string taps) leaves referenceString set.
      state = state.copyWith(
        tunerMode: TunerMode.reference,
        clearReferenceString: true,
        clearPitch: true,
      );
      // Kick off background synthesis for all strings so taps are instant.
      if (state.selectedHarp != null) _precomputeHarpTones(state.selectedHarp!);
    }
  }

  /// For the device layout, which has no modes: leaves reference mode (it
  /// always tunes to the nearest string; a string tap only plays a tone).
  Future<void> prepareTapToHear() => setTunerMode(TunerMode.auto);

  /// Synthesises every string's tone for the current harp, lever range and
  /// A4 in the background, so string taps play at once. Cached tones are
  /// skipped, so repeat calls cost a map lookup per string.
  void precomputeReferenceTones() {
    if (state.selectedHarp != null) _precomputeHarpTones(state.selectedHarp!);
  }

  // ── Reference tone playback ────────────────────────────────────────────────

  /// Whether the device's media volume is at zero, so a reference tone would
  /// be silent. The screen asks on each string tap and warns the user.
  Future<bool> isOutputMuted() => _audioOutput.isMuted();

  /// Tap a string in reference mode: play its tone and pin it as the tuning
  /// target.
  ///
  /// On Android, AudioRecord and MediaPlayer conflict for audio routing while
  /// both are active simultaneously — output ends up on the earpiece instead
  /// of the speaker. To work around this we pause the mic for the duration of
  /// the tone (2 s) and restart it automatically afterward.
  Future<void> playReferenceString(HarpStringModel string) async {
    // Cancel any pending mic-restart from a previous tap.
    _micRestartTimer?.cancel();
    _micRestartTimer = null;
    _armAutoStop(); // a tap counts as using the tuner
    final tap = ++_toneTap;

    state = state.copyWith(
      referenceString: string,
      isPlayingTone: true,
      clearPitch: true,
    );

    // Reset detection history so the next note gets a clean reading.
    _freqHistory.clear();
    _silenceCount = 0;
    _confirmedNote = null;
    _challengeNote = null;
    _challengeCount = 0;
    _pendingFarHz = null;
    _octaveRun.clear();
    _overtoneRun.clear();

    final hz = string.frequencyAt(state.a4Hz.toDouble());

    if (Platform.isIOS) {
      // iOS: AVAudioSession handles mic + speaker concurrently — no routing
      // conflict, as long as the mic's session is .playAndRecord (the
      // vendored mic_stream; its upstream .record silenced every tone).
      // Keep the mic running. Suppress BEFORE play starts so YIN
      // ignores the reference tone during and immediately after playback.
      //
      // The synthesised tone is 2 s long, and bass strings still ring at
      // 1.5 s — loud enough for YIN to lock onto the tone itself. While
      // listening we fade the tone out at 1.1 s (user has heard enough to
      // identify the pitch) and let the remaining 0.4 s of suppression clear
      // room acoustics before detection resumes. With the mic off nothing
      // listens, so the string rings out in full.
      _suppressUntil = DateTime.now().add(const Duration(milliseconds: 1500));
      if (state.isListening) {
        _micRestartTimer = Timer(const Duration(milliseconds: 1100), () {
          _micRestartTimer = null;
          if (_disposed) return;
          _tonePlayer.fadeOutAndStop();
        });
      }
    } else {
      // Android: AudioRecord + MediaPlayer active simultaneously reroutes
      // speaker output to the earpiece. Pause the mic BEFORE play starts to
      // force speaker routing.
      final wasMicActive = _pitchSub != null;
      if (wasMicActive) {
        _pitchSub!.cancel();
        _pitchSub = null;
        _service.stop();
      }
    }

    try {
      await _tonePlayer.play(hz);
    } catch (e, st) {
      // A silent tap looks like a broken app; report it so it can be fixed.
      debugPrint('TunerNotifier: failed to play reference tone: $e');
      CrashReportingService.recordNonFatal(e, st,
          reason: 'reference tone playback failed');
    } finally {
      if (!_disposed) state = state.copyWith(isPlayingTone: false);
    }

    // Android post-play: stop tone explicitly then restart mic with brief
    // suppression to let room echo decay.
    //
    // 300 ms suppression: for bass notes the room echo of a 12%-amplitude
    // tone needs ~300 ms to fall below YIN's detection floor.
    //
    // Use state.isListening (intent) not wasMicActive (actual) — on rapid
    // double-tap the second call sees _pitchSub == null (already stopped by
    // the first tap), so wasMicActive would be false and no restart fires.
    if (!Platform.isIOS && state.isListening && !_disposed) {
      _micRestartTimer = Timer(const Duration(milliseconds: 1400), () async {
        _micRestartTimer = null;
        if (_disposed || !state.isListening || _pitchSub != null) return;
        try {
          await _tonePlayer.fadeOutAndStop();
        } catch (e) {
          debugPrint('TunerNotifier: failed to stop tone in restart timer: $e');
        }
        // A tap during the fade owns the mic now: its own timer restarts it
        // once that tone is done. Restarting here would record over it.
        if (_disposed || !state.isListening || _pitchSub != null) return;
        if (tap != _toneTap) return;
        _suppressUntil = DateTime.now().add(const Duration(milliseconds: 300));
        _attachMicSubscription();
      });
    }
  }

  // ── Settings ────────────────────────────────────────────────────────────────

  Future<void> togglePreferFlats() async {
    final newPreferFlats = !state.preferFlats;
    // Reset hysteresis so the new accidental notation takes effect on the
    // next pitch frame rather than waiting out the challenge counter.
    _confirmedNote = null;
    _challengeNote = null;
    _challengeCount = 0;
    if (state.detectedHz != null && state.selectedHarp == null) {
      // No harp selected: recalculate chromatic note name with new preference.
      final info = MusicUtils.frequencyToNoteInfo(
        state.detectedHz!,
        preferFlats: newPreferFlats,
        pedalHarp: false,
        a4Hz: state.a4Hz.toDouble(),
      );
      state = state.copyWith(
        preferFlats: newPreferFlats,
        closestNoteName: info.noteName,
        cents: info.cents,
      );
    } else {
      // Harp selected: note name comes from the closest string label and does
      // not depend on preferFlats; just update the flag.
      state = state.copyWith(preferFlats: newPreferFlats);
    }
    try {
      _prefs ??= await SharedPreferences.getInstance();
      await _prefs!.setBool(_kPreferFlatsKey, newPreferFlats);
    } catch (e) {
      debugPrint('TunerNotifier: failed to save preferFlats: $e');
    }
  }

  Future<void> setA4Hz(int hz) async {
    final clamped = hz.clamp(_kA4HzMin, _kA4HzMax);
    if (state.detectedHz != null) {
      if (state.selectedHarp != null) {
        // Harp mode: note name is the harp string label (unchanged when a4Hz
        // shifts); recalculate cents against the calibrated string frequency.
        final harpStrings = HarpPresets.stringsFor(
            state.selectedHarp!, leverStringCount: state.leverStringCount,
            leverTopIndex: state.leverTopIndex);
        final closest = MusicUtils.closestString(state.detectedHz!, harpStrings);
        if (closest != null) {
          state = state.copyWith(
            a4Hz: clamped,
            cents: MusicUtils.centsFromTarget(
                state.detectedHz!, closest.frequencyAt(clamped.toDouble())),
          );
        } else {
          state = state.copyWith(a4Hz: clamped);
        }
      } else {
        final info = MusicUtils.frequencyToNoteInfo(
          state.detectedHz!,
          preferFlats: state.preferFlats,
          pedalHarp: false,
          a4Hz: clamped.toDouble(),
        );
        state = state.copyWith(
          a4Hz: clamped,
          closestNoteName: info.noteName,
          cents: info.cents,
        );
      }
    } else {
      state = state.copyWith(a4Hz: clamped);
    }
    try {
      _prefs ??= await SharedPreferences.getInstance();
      await _prefs!.setInt(_kA4HzKey, clamped);
    } catch (e) {
      debugPrint('TunerNotifier: failed to save a4Hz: $e');
    }
  }

  /// Changes the string count. A range the user picked keeps its top string
  /// (moving up only if the pool runs out at the bass end); the default range
  /// follows the count's own default.
  Future<void> setLeverStringCount(int count) async {
    final custom = state.leverTopIndex != null;
    final (clamped, top) =
        HarpPresets.leverRange(count, state.leverTopIndex);
    await _setLeverLayout(clamped, custom ? top : null);
  }

  /// Sets the lowest and highest lever strings as [HarpPresets.leverPool]
  /// indices. Ignored when the span falls outside 19–40 strings. The range
  /// is stored as the user's own from then on, even when it matches a
  /// count's default, so the count slider keeps its top string.
  Future<void> setLeverRange(int bottomIndex, int topIndex) async {
    final count = topIndex - bottomIndex + 1;
    if (bottomIndex < 0 ||
        topIndex >= HarpPresets.leverPool.length ||
        count < _kLeverStringMin ||
        count > _kLeverStringMax) {
      return;
    }
    await _setLeverLayout(count, topIndex);
  }

  /// [custom] is the user's top string, or `null` for the count's default.
  Future<void> _setLeverLayout(int count, int? custom) async {
    state = state.copyWith(
      leverStringCount: count,
      leverTopIndex: custom,
      clearLeverTopIndex: custom == null,
    );
    try {
      _prefs ??= await SharedPreferences.getInstance();
      await _prefs!.setInt(_kLeverStringCountKey, count);
      if (custom == null) {
        await _prefs!.remove(_kLeverTopIndexKey);
      } else {
        await _prefs!.setInt(_kLeverTopIndexKey, custom);
      }
    } catch (e) {
      debugPrint('TunerNotifier: failed to save leverStringCount: $e');
    }
  }

  /// Shows or hides the scientific octave on the gauge with a harp.
  /// Only offered with a harp selected (no instrument always shows it), so
  /// the saved choice is kept untouched while no instrument is selected.
  Future<void> toggleShowScientificOctave() async {
    final newVal = !state.showScientificOctave;
    state = state.copyWith(showScientificOctave: newVal);
    try {
      _prefs ??= await SharedPreferences.getInstance();
      await _prefs!.setBool(_kShowScientificOctaveKey, newVal);
    } catch (e) {
      debugPrint('TunerNotifier: failed to save showScientificOctave: $e');
    }
  }

  Future<void> toggleShowTuningReminder() async {
    final newVal = !state.showTuningReminder;
    state = state.copyWith(showTuningReminder: newVal);
    try {
      _prefs ??= await SharedPreferences.getInstance();
      await _prefs!.setBool(_kShowTuningReminderKey, newVal);
    } catch (e) {
      debugPrint('TunerNotifier: failed to save showTuningReminder: $e');
    }
  }

  /// The first-launch usage stats notice was answered or dismissed: don't
  /// show it again on this install.
  Future<void> markUsageStatsNoticeSeen() async {
    state = state.copyWith(usageStatsNoticeDue: false);
    try {
      _prefs ??= await SharedPreferences.getInstance();
      await _prefs!.setBool(_kUsageStatsNoticeSeenKey, true);
    } catch (e) {
      debugPrint('TunerNotifier: failed to save usage stats notice: $e');
    }
  }

  /// Flips "Share anonymous usage stats". Turning it off sends one opt-out
  /// record saying where ([source]) before collection stops.
  Future<void> toggleShareUsageStats(
      {UsageStatsOffSource source = UsageStatsOffSource.settings}) async {
    final newVal = !state.shareUsageStats;
    state = state.copyWith(shareUsageStats: newVal);
    if (!newVal) unawaited(AnalyticsService.instance.recordOptOut(source));
    await AnalyticsService.instance.setEnabled(newVal);
    try {
      _prefs ??= await SharedPreferences.getInstance();
      await _prefs!.setBool(_kShareUsageStatsKey, newVal);
    } catch (e) {
      debugPrint('TunerNotifier: failed to save shareUsageStats: $e');
    }
  }

  Future<void> setSelectedHarp(HarpType? harp) async {
    if (harp == null) {
      // Deselecting instrument: also exit reference mode
      await _tonePlayer.stop();
      state = state.copyWith(
        clearSelectedHarp: true,
        tunerMode: TunerMode.auto,
        clearReferenceString: true,
        isPlayingTone: false,
      );
    } else {
      // Harps always show flats (B♭ convention) — their note names come from
      // the string labels, which never read preferFlats. So the user's
      // no-instrument choice is left as is, not overwritten, and comes back
      // when they switch to no instrument again.
      state = state.copyWith(selectedHarp: harp);
      // If already in reference mode, precompute tones for the new harp.
      if (state.tunerMode == TunerMode.reference) _precomputeHarpTones(harp);
    }
    try {
      _prefs ??= await SharedPreferences.getInstance();
      if (harp == null) {
        await _prefs!.setString(_kHarpTypeKey, _kHarpTypeNone);
      } else {
        await _prefs!.setString(_kHarpTypeKey, harp.name);
      }
    } catch (e) {
      debugPrint('TunerNotifier: failed to save harpType: $e');
    }
    // Set here or in Settings, the instrument is known: don't ask any more.
    await closeInstrumentQuestion();
  }

  /// The instrument question is answered or dismissed: never ask again.
  Future<void> closeInstrumentQuestion() async {
    if (!state.instrumentQuestionDue) return;
    state = state.copyWith(instrumentQuestionDue: false);
    try {
      _prefs ??= await SharedPreferences.getInstance();
      await _prefs!.remove(kInstrumentQuestionDueKey);
    } catch (e) {
      debugPrint('TunerNotifier: failed to save instrument question: $e');
    }
  }

  // ── Pitch processing ───────────────────────────────────────────────────────

  // Dispatch to the platform-specific corrector. iOS and Android ship
  // independently-tuned algorithms frozen to their respective store versions.
  void _onPitchResult(PitchResult? result) {
    if (_detectionAlgo == DetectionAlgo.ios) {
      _onPitchResultIos(result);
    } else {
      _onPitchResultAndroid(result);
    }
  }

  // ── iOS corrector (App Store v1.1.10) ─────────────────────────────────────
  // Frozen to the iOS store version: octave-only correction, whole-ring
  // stability gate, instant first-acquisition, and a first-null reset. Kept
  // separate from the Android corrector so platform tuning never crosses over.
  void _onPitchResultIos(PitchResult? result) {
    if (result == null) {
      _silenceCount++;
      if (_silenceCount == 1) {
        // First silence frame: reset detection state immediately so the next
        // note has a clean history and no hysteresis blocking. Display stays
        // fully bright until _kStaleFrames to avoid flicker between notes.
        _freqHistory.clear();
        _confirmedNote = null;
        _challengeNote = null;
        _challengeCount = 0;
        _pendingFarHz = null;
        _octaveRun.clear();
        _overtoneRun.clear();
      } else if (_silenceCount == _kStaleFrames && !state.isStale) {
        // Sustained silence: dim the display to signal stale reading
        if (state.cents != null) state = state.copyWith(isStale: true);
      } else if (_silenceCount >= _kHoldFrames) {
        // Long silence: wipe the display too
        _silenceCount = 0;
        state = state.copyWith(clearPitch: true); // also resets isStale
      }
      return;
    }

    // Suppress pitch updates briefly after playing a reference tone so the
    // speaker output doesn't confuse the pitch detector.
    if (_suppressUntil != null && DateTime.now().isBefore(_suppressUntil!)) {
      return;
    }

    // Signal returned — reset silence tracking
    _silenceCount = 0;

    final hz = result.frequency;

    // Octave correction + outlier rejection
    if (_freqHistory.isNotEmpty) {
      final med = _median(_freqHistory);
      final centsDiff = 1200 * log(hz / med) / ln2;
      if (centsDiff.abs() > 150) {
        final corrected = _octaveCorrectIos(hz, med);
        if (corrected != null) {
          _pendingFarHz = null;
          _overtoneRun.clear();
          if (_octaveRun.isNotEmpty &&
              (1200 * log(hz / _octaveRun.last) / ln2).abs() >= 150) {
            _octaveRun.clear();
          }
          _octaveRun.add(hz);
          if (_octaveRun.length > _kOctaveSwitchFrames) _octaveRun.removeAt(0);
          final upward = hz > med;
          if (_octaveRun.length >= _kOctaveSwitchFrames &&
              !(upward && med < _kOctaveUpMinHz)) {
            // A sustained octave-off run is a real octave change, not an
            // overtone flash. Re-anchor on the raw readings; the challenge
            // gate below still has to pass before auto mode relabels.
            _freqHistory.clear();
            _octaveRun.forEach(_addToHistory);
            _octaveRun.clear();
            _challengeNote = null;
            _challengeCount = 0;
          } else {
            _addToHistory(corrected);
          }
        } else if (_overtoneIos(hz, med) && !_nearerReferenceIos(hz, med)) {
          // An overtone of the held note (D2's 3rd harmonic reads as A, E♭'s
          // 5th as G). Dropped like an outlier, and it breaks any pending far
          // pair, so two overtone frames in a row can't pass as a note change.
          // Only a sustained agreeing run re-anchors: a string really plucked
          // at that pitch while the held one still rings. In reference mode a
          // reading nearer the pinned string than the held note is that string
          // being plucked, so it keeps the fast far-pair path.
          _pendingFarHz = null;
          _octaveRun.clear();
          if (_overtoneRun.isNotEmpty &&
              (1200 * log(hz / _overtoneRun.last) / ln2).abs() >= 150) {
            _overtoneRun.clear();
          }
          _overtoneRun.add(hz);
          if (_overtoneRun.length < _kOvertoneSwitchFrames) return;
          _freqHistory.clear();
          _overtoneRun.forEach(_addToHistory);
          _overtoneRun.clear();
          _challengeNote = null;
          _challengeCount = 0;
        } else if (_pendingFarHz != null &&
            (1200 * log(hz / _pendingFarHz!) / ln2).abs() < 150) {
          // Second consecutive far frame agreeing with the first — a genuine
          // note change, not a stray glitch. This is the main switch path when
          // the previous string is still ringing (octave and overtone runs are
          // the slower ones): YIN keeps emitting pitched frames, so the
          // first-silence reset never fires. Flush the stale
          // history so the new note accumulates cleanly, and reset the
          // challenge counter so disjoint wrong-note bursts can't ratchet it
          // up across flushes. In auto mode the challenge gate below still
          // demands _challengeNeededIos consecutive stable candidates before
          // the display moves; in reference mode the 3-frame stability window
          // is the only filter — intentional, so the pinned string's gauge
          // recovers without a silence gap.
          _freqHistory.clear();
          _addToHistory(_pendingFarHz!);
          _addToHistory(hz);
          _pendingFarHz = null;
          _octaveRun.clear();
          _overtoneRun.clear();
          _challengeNote = null;
          _challengeCount = 0;
        } else {
          // First far frame: a lone outlier (harmonic glitch, attack
          // transient) must not disturb the smoothing ring. Hold it pending;
          // it only counts if the very next frame agrees with it.
          _pendingFarHz = hz;
          _octaveRun.clear();
          _overtoneRun.clear();
          return;
        }
      } else {
        _pendingFarHz = null;
        _octaveRun.clear();
        _overtoneRun.clear();
        _addToHistory(hz);
      }
    } else {
      _addToHistory(hz);
    }

    // Stability gate (over the whole history ring)
    if (_freqHistory.length < _stableNeeded) return;
    if (_centSpread(_freqHistory) > _stableCents) return;

    final stableHz = _median(_freqHistory);

    // ── Reference mode: measure cents relative to the pinned string ──────────
    if (state.tunerMode == TunerMode.reference && state.referenceString == null) {
      return;
    }
    if (state.tunerMode == TunerMode.reference && state.referenceString != null) {
      final refHz    = state.referenceString!.frequencyAt(state.a4Hz.toDouble());
      final refCents = (1200 * log(stableHz / refHz) / ln2).clamp(-100.0, 100.0);
      state = state.copyWith(
        isStale: false,
        detectedHz: stableHz,
        closestNoteName: state.referenceString!.label,
        cents: refCents,
      );
      return;
    }

    // ── Auto mode: find the closest note ────────────────────────────────────
    final String noteName;
    final double centsVal;
    if (state.selectedHarp != null) {
      final harpStrings = HarpPresets.stringsFor(
        state.selectedHarp!,
        leverStringCount: state.leverStringCount,
        leverTopIndex: state.leverTopIndex,
      );
      final closest = MusicUtils.closestString(stableHz, harpStrings);
      if (closest == null) return;
      noteName = closest.label;
      centsVal = MusicUtils.centsFromTarget(
          stableHz, closest.frequencyAt(state.a4Hz.toDouble()));
    } else {
      final info = MusicUtils.frequencyToNoteInfo(
        stableHz,
        preferFlats: state.preferFlats,
        pedalHarp: false,
        a4Hz: state.a4Hz.toDouble(),
      );
      noteName = info.noteName;
      centsVal = info.cents;
    }

    // Hysteresis: instant first acquisition, challenge-gated switching.
    if (_confirmedNote == null || _confirmedNote == noteName) {
      _confirmedNote = noteName;
      _challengeNote = null;
      _challengeCount = 0;
      state = state.copyWith(
        isStale: false,
        detectedHz: stableHz,
        closestNoteName: noteName,
        cents: centsVal,
      );
    } else {
      if (_challengeNote == noteName) {
        _challengeCount++;
      } else {
        _challengeNote = noteName;
        _challengeCount = 1;
      }
      if (_challengeCount >= _challengeNeededIos) {
        _confirmedNote = noteName;
        _challengeNote = null;
        _challengeCount = 0;
        state = state.copyWith(
          isStale: false,
          detectedHz: stableHz,
          closestNoteName: noteName,
          cents: centsVal,
        );
      }
    }
  }

  // ── Android corrector (Play Store v1.1.11) ────────────────────────────────
  // Frozen to the Android store version: full harmonic correction (octave,
  // twelfth, two-octave, plus bass inter-harmonic < 250 Hz), sliding stability
  // window, null-frame tolerance, and challenge-gated acquisition — tuned for
  // slow Android devices. Kept separate from the iOS corrector.
  void _onPitchResultAndroid(PitchResult? result) {
    if (result == null) {
      _silenceCount++;
      // Isolated nulls are NOT treated as note ends. On slow Android devices
      // YIN emits null frames intermittently while a string is still ringing
      // (true/null/true/null), and _silenceCount resets to 0 on every pitched
      // frame — so a single null must not disturb history or the acquisition
      // counter, or notes could never confirm. Detection state is only reset
      // on SUSTAINED silence (the note has genuinely stopped).
      if (_silenceCount == _kStaleFrames) {
        // ~1.4s of continuous silence: the note has stopped. Clear detection
        // state so the next note acquires fresh, and dim the display.
        _freqHistory.clear();
        _confirmedNote = null;
        _challengeNote = null;
        _challengeCount = 0;
        if (!state.isStale && state.cents != null) {
          state = state.copyWith(isStale: true);
        }
      } else if (_silenceCount >= _kHoldFrames) {
        // ~2s of silence: wipe the display too.
        _silenceCount = 0;
        _freqHistory.clear();
        _confirmedNote = null;
        _challengeNote = null;
        _challengeCount = 0;
        state = state.copyWith(clearPitch: true); // also resets isStale
      }
      return;
    }

    // Suppress pitch updates briefly after playing a reference tone so the
    // speaker output doesn't confuse the pitch detector.
    if (_suppressUntil != null && DateTime.now().isBefore(_suppressUntil!)) {
      return;
    }

    // Signal returned — reset silence tracking
    _silenceCount = 0;

    final hz = result.frequency;

    // Octave correction + outlier rejection
    if (_freqHistory.isNotEmpty) {
      final med = _median(_freqHistory);
      final centsDiff = 1200 * log(hz / med) / ln2;
      if (centsDiff.abs() > 150) {
        final corrected = _octaveCorrectAndroid(hz, med);
        if (corrected == null) {
          // Too far for harmonic correction — a genuine note change, not a YIN
          // harmonic error (those are corrected above). Clear the stale history
          // so the new note accumulates cleanly and isn't dragged back to the
          // old note by the median/correction. The confirmation counter below
          // still gates the actual switch, so a brief attack transient lands
          // at most one or two challenge frames and never reaches the display.
          _freqHistory.clear();
          _addToHistory(hz);
        } else {
          _addToHistory(corrected);
        }
      } else {
        _addToHistory(hz);
      }
    } else {
      _addToHistory(hz);
    }

    // Stability gate + pitch estimate over the most recent _stableNeeded
    // readings (a sliding window), not the whole ring buffer. The window fills
    // with a new pitch in _stableNeeded frames, so a half-step move — which
    // stays under the 150¢ clear threshold and therefore does NOT flush history
    // — still switches in a few frames instead of waiting for the full
    // _historyLen ring to drain (the half-step lag).
    //
    // _stableNeeded is 3: the median of 3 ignores a single outlier frame (the
    // glitch becomes the min or max, the middle reading wins) and only moves
    // when the true pitch moves — so the cents reading stays steady and a stray
    // octave/harmonic frame can't jerk the note. A median of 2 is just the
    // average of the last two readings: it slides every frame and weights an
    // outlier at 50%, which is what made the display float.
    if (_freqHistory.length < _stableNeeded) return;
    final recent = _freqHistory.sublist(_freqHistory.length - _stableNeeded);
    if (_centSpread(recent) > _stableCents) return;

    final stableHz = _median(recent);

    // ── Reference mode: measure cents relative to the pinned string ──────────
    // If no string has been tapped yet, suppress all updates — the gauge should
    // stay blank rather than silently behaving like auto mode.
    if (state.tunerMode == TunerMode.reference && state.referenceString == null) {
      return;
    }
    if (state.tunerMode == TunerMode.reference && state.referenceString != null) {
      final refHz    = state.referenceString!.frequencyAt(state.a4Hz.toDouble());
      final refCents = (1200 * log(stableHz / refHz) / ln2).clamp(-100.0, 100.0);
      state = state.copyWith(
        isStale: false,
        detectedHz: stableHz,
        closestNoteName: state.referenceString!.label,
        cents: refCents,
      );
      return;
    }

    // ── Auto mode: find the closest note ────────────────────────────────────
    // When a harp is selected, snap to the nearest harp string so the note
    // name and gauge cents always reference the same string the visualizer
    // highlights. Harp strings only carry ♭ or natural accidentals, so no ♯
    // note names can appear even when preferFlats is set.
    final String noteName;
    final double centsVal;
    if (state.selectedHarp != null) {
      final harpStrings = HarpPresets.stringsFor(
        state.selectedHarp!,
        leverStringCount: state.leverStringCount,
        leverTopIndex: state.leverTopIndex,
      );
      final closest = MusicUtils.closestString(stableHz, harpStrings);
      if (closest == null) return;
      noteName = closest.label;
      centsVal = MusicUtils.centsFromTarget(
          stableHz, closest.frequencyAt(state.a4Hz.toDouble()));
    } else {
      final info = MusicUtils.frequencyToNoteInfo(
        stableHz,
        preferFlats: state.preferFlats,
        pedalHarp: false,
        a4Hz: state.a4Hz.toDouble(),
      );
      noteName = info.noteName;
      centsVal = info.cents;
    }

    // Confirm / switch with hysteresis. A candidate note must persist for
    // _challengeNeededAndroid consecutive stability-passing frames before shown.
    // This applies to BOTH first acquisition (no confirmed note) and switching,
    // so a brief attack-transient sub-harmonic — e.g. plucking D5 momentarily
    // reading as its sub-harmonic G before the string settles — lands at most
    // one or two challenge frames and never flashes on screen. Re-affirming the
    // note already displayed is instant, so holding/tuning a string has no lag.
    if (_confirmedNote == noteName) {
      _challengeNote = null;
      _challengeCount = 0;
      state = state.copyWith(
        isStale: false,
        detectedHz: stableHz,
        closestNoteName: noteName,
        cents: centsVal,
      );
    } else {
      if (_challengeNote == noteName) {
        _challengeCount++;
      } else {
        _challengeNote = noteName;
        _challengeCount = 1;
      }
      if (_challengeCount >= _challengeNeededAndroid) {
        _confirmedNote = noteName;
        _challengeNote = null;
        _challengeCount = 0;
        state = state.copyWith(
          isStale: false,
          detectedHz: stableHz,
          closestNoteName: noteName,
          cents: centsVal,
        );
      }
    }
  }

  void _addToHistory(double hz) {
    _freqHistory.add(hz);
    if (_freqHistory.length > _historyLen) _freqHistory.removeAt(0);
  }

  double _median(List<double> list) {
    final s = List<double>.from(list)..sort();
    final m = s.length ~/ 2;
    return s.length.isOdd ? s[m] : (s[m - 1] + s[m]) / 2;
  }

  double _centSpread(List<double> list) {
    final s = List<double>.from(list)..sort();
    return 1200 * log(s.last / s.first) / ln2;
  }

  // iOS corrector (App Store v1.1.10): octave-only correction. Pulls a reading
  // that landed exactly an octave off the held note back into [reference]'s
  // octave. Returns null for anything that isn't a ×2/÷2 octave error — i.e. a
  // genuine note change.
  double? _octaveCorrectIos(double hz, double reference) {
    for (final factor in [2.0, 0.5]) {
      final candidate = hz * factor;
      final cents = 1200 * log(candidate / reference) / ln2;
      if (cents.abs() < 80) return candidate;
    }
    return null;
  }

  // iOS corrector: true when [hz] sits on an overtone of the held note at
  // [reference] — its 3rd–6th harmonic, or the 3rd/5th harmonic of the octave
  // below (×1.5, ×2.5), for when the bass fundamental is too weak for the mic
  // and the history holds the 2nd harmonic. Upward only: a lower reading is a
  // new, lower string. ×2 is the octave corrector's job.
  bool _overtoneIos(double hz, double reference) {
    for (final ratio in const [1.5, 2.5, 3.0, 4.0, 5.0, 6.0]) {
      final cents = 1200 * log(hz / (reference * ratio)) / ln2;
      if (cents.abs() < _kOvertoneCents) return true;
    }
    return false;
  }

  bool _nearerReferenceIos(double hz, double held) {
    final ref = state.referenceString;
    if (state.tunerMode != TunerMode.reference || ref == null) return false;
    final refHz = ref.frequencyAt(state.a4Hz.toDouble());
    return (log(hz / refHz)).abs() < (log(held / refHz)).abs();
  }

  // Android corrector (Play Store v1.1.11): pulls a reading that landed on a
  // harmonic (or sub-harmonic) of the note back to the fundamental in
  // [reference]'s octave. YIN regularly latches onto the 2nd or 3rd harmonic of
  // a plucked string — e.g. D4's 3rd harmonic ≈ A5, C4's 3rd ≈ G5, C4's sub-3rd
  // ≈ F2 — which would otherwise read as a different (wrong) note that snaps
  // "in tune". Trying ×2/÷2 (octave), ×3/÷3 (twelfth) and ×4/÷4 (two octaves)
  // covers the harmonics strong enough for YIN to misfire on. Returns null when
  // no harmonic ratio lands within 80 cents — i.e. a genuine note change.
  double? _octaveCorrectAndroid(double hz, double reference) {
    for (final factor in [2.0, 0.5, 3.0, 1 / 3, 4.0, 0.25]) {
      final candidate = hz * factor;
      final cents = 1200 * log(candidate / reference) / ln2;
      if (cents.abs() < 80) return candidate;
    }
    // Bass strings (< 250 Hz) have a weak fundamental, so YIN jumps BETWEEN
    // harmonics frame to frame — e.g. a ~61 Hz string read as its 2nd harmonic
    // (124 Hz) one frame and its 3rd (184 Hz) the next. Those differ by 3:2,
    // 4:3, etc. — not a simple multiple of the fundamental — so the factors
    // above miss them and the note flips (C♭ ↔ G♭). Snap these inter-harmonic
    // ratios too, but ONLY in the bass: higher up the same ratios are genuine
    // fifths/fourths between real strings (e.g. A4 → E5) that must NOT collapse.
    if (reference < 250) {
      for (final factor in [3 / 2, 2 / 3, 4 / 3, 3 / 4]) {
        final candidate = hz * factor;
        final cents = 1200 * log(candidate / reference) / ln2;
        if (cents.abs() < 80) return candidate;
      }
    }
    return null;
  }

  // ── Test hooks ─────────────────────────────────────────────────────────────

  @visibleForTesting
  void handlePitchResult(PitchResult? result) => _onMicFrame(result);

  @visibleForTesting
  void setStateForTest(TunerState s) => state = s;

}

final tunerProvider = NotifierProvider<TunerNotifier, TunerState>(
  TunerNotifier.new,
);
