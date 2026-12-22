import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:permission_handler/permission_handler.dart';

import '../data/harp_presets.dart';
import '../l10n/app_localizations.dart';
import '../models/harp_string_model.dart';
import '../models/harp_type.dart';
import '../providers/layout_provider.dart';
import '../providers/locale_provider.dart';
import '../providers/tuner_provider.dart';
import '../services/analytics_service.dart';
import '../services/feedback_service.dart';
import '../services/tuning_analytics.dart';
import '../services/pitch_detection_service.dart' show MicErrorKind;
import '../widgets/mic_alert_banner.dart';
import '../theme/app_theme.dart';
import '../theme/theme_provider.dart';
import '../widgets/device_tuner.dart';
import '../widgets/feedback_dialog.dart';
import '../widgets/instrument_question.dart';
import '../widgets/layout_offer.dart';
import '../widgets/layout_preview.dart';
import '../widgets/mode_toggle.dart';
import '../widgets/note_text.dart';
import '../widgets/settings_display.dart';
import '../widgets/string_visualizer.dart';
import '../widgets/tuner_gauge.dart';
import '../widgets/usage_stats_notice.dart';
import '../widgets/wood_surface.dart';

class TunerScreen extends ConsumerStatefulWidget {
  const TunerScreen({super.key});

  @override
  ConsumerState<TunerScreen> createState() => _TunerScreenState();
}

class _TunerScreenState extends ConsumerState<TunerScreen>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late AnimationController _listenBtnCtrl;

  // ── Failed-session feedback nudge state ───────────────────────────────────
  // We nudge for feedback when a tuning session ends without ever locking a
  // note — the moment a frustrated user gives up. Gated so it's never naggy:
  // the session must be long enough to be a real attempt, and we ask at most
  // once per app run.
  DateTime? _sessionStart;
  bool _lockedThisSession = false;
  bool _troubleNudgeShown = false;
  static const _minSessionForNudge = Duration(seconds: 8);

  // Usage analytics: tuning sessions, activation milestones, harp in use.
  final _tuningAnalytics = TuningAnalytics();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _listenBtnCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat(reverse: true);
    // Warm the pitch-detection isolate while the user is reading the screen, so
    // the first mic tap detects without the ~260 ms cold spawn. Post-frame so
    // the provider is fully built before we touch it.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ref.read(tunerProvider.notifier).prewarmDetector();
      unawaited(ref.read(tunerThemeProvider.notifier).reportInUse());
      // Prefs usually finish loading after this, and the listeners in
      // build() catch it then; this covers them having loaded first.
      _showNextNotice();
    });
  }

  // One-time notices (usage stats, the instrument question, the device
  // layout offer) show one at a time: each one, when it closes, hands over
  // to the next one due.
  bool _noticeOpen = false;
  void _showNextNotice() {
    if (_noticeOpen || !mounted) return;
    if (ref.read(tunerProvider).usageStatsNoticeDue) {
      _showUsageStatsNotice();
    } else if (ref.read(tunerProvider).instrumentQuestionDue) {
      _askInstrument();
    } else if (ref.read(layoutProvider).offerDue) {
      _showLayoutOffer();
    }
  }

  // One-time "usage stats are on" notice. Marked seen as soon as it shows,
  // so it never comes back, whatever the user does with it. "Go to Settings"
  // opens the sheet at the switch, where the user decides. The instrument
  // question follows once the sheet closes (the tuner needs the answer),
  // unless it was set there; the layout offer waits for the next launch.
  Future<void> _showUsageStatsNotice() async {
    _noticeOpen = true;
    unawaited(ref.read(tunerProvider.notifier).markUsageStatsNoticeSeen());
    final goToSettings = await showUsageStatsNotice(context);
    _noticeOpen = false;
    if (!mounted) return;
    if (goToSettings == true) {
      await _showSettings(context, focus: SettingsSection.usageStats);
      if (mounted && ref.read(tunerProvider).instrumentQuestionDue) {
        _showNextNotice();
      }
    } else {
      _showNextNotice();
    }
  }

  // One-time question for new installs: which instrument to tune. Without it
  // everyone starts on the lever harp, and a pedal harp's flats read out of
  // tune against its strings. No answer (back gesture) keeps the lever harp;
  // either way a note then says where to change it.
  Future<void> _askInstrument() async {
    _noticeOpen = true;
    final tuner = ref.read(tunerProvider.notifier);
    final analytics = AnalyticsService.instance;
    unawaited(analytics.log('instrument_question_shown'));
    final answer = await showInstrumentQuestion(context);
    // choice: lever / pedal / other / dismissed (Android back gesture).
    unawaited(analytics.log('instrument_question_answered',
        {'choice': answer?.name ?? 'dismissed'}));
    if (answer != null) {
      await tuner.setSelectedHarp(answer.harp);
    } else {
      await tuner.closeInstrumentQuestion();
    }
    _noticeOpen = false;
    if (!mounted) return;
    _showChangeInstrumentNote();
    _showNextNotice();
  }

  // Where to change the instrument later: its key on the tuner, which glows
  // while the note is up, or Settings, which the button opens there.
  bool _pointAtInstrument = false;
  void _showChangeInstrumentNote() {
    final l10n = AppLocalizations.of(context)!;
    setState(() => _pointAtInstrument = true);
    _showNote(
      message: l10n.instrumentChangeSnack(l10n.settingsDisplayLabelInstrument),
      actionLabel: l10n.settingsTitle,
      onAction: () =>
          _showSettings(context, focus: SettingsSection.instrument),
    ).closed.then((_) {
      if (mounted) setState(() => _pointAtInstrument = false);
    });
  }

  // One-time offer of the device layout, for every install, new or updated.
  // Marked seen as soon as it shows. "Try it" switches layout and offers a
  // way straight back; "Maybe later" (or back) says the picker is in
  // Settings, with a button there.
  Future<void> _showLayoutOffer() async {
    _noticeOpen = true;
    final layout = ref.read(layoutProvider.notifier);
    final analytics = AnalyticsService.instance;
    unawaited(layout.markOfferSeen());
    unawaited(analytics.log('layout_offer_shown',
        {'theme': ref.read(tunerThemeProvider).id}));
    final accepted = await showDeviceLayoutOffer(context);
    // choice: try / not_now / dismissed (Android back gesture).
    unawaited(analytics.log('layout_offer_answered', {
      'choice': switch (accepted) {
        true => 'try',
        false => 'not_now',
        null => 'dismissed',
      },
    }));
    if (accepted == true) {
      await layout.setLayout(TunerLayout.device,
          source: LayoutChangeSource.offer);
      if (mounted) _showSwitchBackNote();
    } else if (mounted) {
      unawaited(analytics.log('layout_later_shown'));
      _showLaterNote();
    }
    _noticeOpen = false;
    _showNextNotice();
  }

  // Right after "Try it": a note that the layout changed, with a button
  // straight back to the classic one, for whoever doesn't like what they
  // see. Settings › Layout does the same later.
  void _showSwitchBackNote() => _showNote(
        message: AppLocalizations.of(context)!.layoutSwitchedSnack,
        actionLabel: AppLocalizations.of(context)!.layoutSwitchBackBtn,
        onAction: () => ref.read(layoutProvider.notifier).setLayout(
            TunerLayout.classic,
            source: LayoutChangeSource.switchBack),
      );

  // After "Maybe later": the new layout waits in Settings, and the button
  // opens them on the layout picker (the sheet's first section).
  void _showLaterNote() => _showNote(
        message: AppLocalizations.of(context)!.layoutLaterSnack,
        actionLabel: AppLocalizations.of(context)!.settingsTitle,
        onAction: () {
          unawaited(AnalyticsService.instance.log('layout_later_settings'));
          _showSettings(context);
        },
      );

  // The note that follows a one-time notice: a message and one action, 8 s.
  ScaffoldFeatureController<SnackBar, SnackBarClosedReason> _showNote({
    required String message,
    required String actionLabel,
    required VoidCallback onAction,
  }) {
    final theme = ref.read(tunerThemeProvider);
    final messenger = ScaffoldMessenger.of(context);
    final contentColor = _snackContentColor(theme);
    final actionColor = theme.brightness == Brightness.light
        ? theme.bg.withValues(alpha: 0.75)
        : theme.inTune;
    return messenger.showSnackBar(
      _floatingSnackBar(
        theme,
        duration: const Duration(seconds: 8),
        content: Row(
          children: [
            Expanded(
              child: Text(message,
                  style: theme.sans(16, color: contentColor)),
            ),
            const SizedBox(width: 16),
            Semantics(
              button: true,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () {
                  messenger.hideCurrentSnackBar();
                  onAction();
                },
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 44),
                  child: Center(
                    widthFactor: 1,
                    child: Text(
                      actionLabel,
                      style: theme.sans(18,
                          weight: FontWeight.w700, color: actionColor),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final disable = MediaQuery.disableAnimationsOf(context);
    if (disable) {
      _listenBtnCtrl.stop();
      _listenBtnCtrl.value = 0.5;
    } else if (!_listenBtnCtrl.isAnimating) {
      _listenBtnCtrl.repeat(reverse: true);
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState lifecycleState) {
    if (lifecycleState == AppLifecycleState.resumed) {
      ref.read(tunerProvider.notifier).reassertScreenWake();
      _tuningAnalytics.resume(ref.read(tunerProvider));
      unawaited(ref.read(tunerThemeProvider.notifier).reportInUse());
    } else if (lifecycleState == AppLifecycleState.paused) {
      // Closing the app mid-tuning ends the analytics session; otherwise it
      // would never send tuning_end and its mode would go uncounted.
      _tuningAnalytics.suspend();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _listenBtnCtrl.dispose();
    _tappedTimer?.cancel();
    super.dispose();
  }

  // ── Device layout: no modes ────────────────────────────────────────────────

  // The string last tapped in the device layout, lit on the rail until
  // detection resumes (the build drops it once a pitch is detected again) or
  // at most 2 s. Kept here, not from TunerState.isPlayingTone, which clears
  // as soon as playback starts rather than when the tone ends.
  HarpStringModel? _tappedString;
  Timer? _tappedTimer;
  static const _tappedHighlight = Duration(seconds: 2);

  void _onDeviceStringTap(HarpStringModel s) {
    final notifier = ref.read(tunerProvider.notifier);
    _tappedTimer?.cancel();
    setState(() => _tappedString = s);
    _tappedTimer = Timer(_tappedHighlight, () {
      if (mounted) setState(() => _tappedString = null);
    });
    // Once this tone has started, warm every string's tone, like entering
    // reference mode in the classic layout (later taps find them cached, a
    // no-op). Not before: the tapped tone would queue behind them.
    notifier.playReferenceString(s).whenComplete(() {
      if (mounted) notifier.precomputeReferenceTones();
    });
    _warnIfVolumeOff();
  }

  // The device layout always tunes to the nearest string. One pending leave
  // at a time: setTunerMode awaits the tone stop before the mode flips, and
  // every state change meanwhile would queue another.
  bool _leavingReference = false;
  void _leaveReferenceMode() {
    if (_leavingReference) return;
    _leavingReference = true;
    Future.microtask(() async {
      try {
        if (mounted) await ref.read(tunerProvider.notifier).prepareTapToHear();
      } finally {
        _leavingReference = false;
      }
    });
  }

  // True while the tuning reminder is on screen. Other snackbars replace it
  // (hideCurrentSnackBar), so code that hides "the reminder" checks this first
  // instead of closing whatever snackbar happens to be current.
  ScaffoldFeatureController<SnackBar, SnackBarClosedReason>? _reminder;
  bool get _reminderShowing => _reminder != null;

  void _showTuningReminderSnackBar(HarpType harp, TunerThemeData theme) {
    final l10n = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    final text = harp == HarpType.pedalHarp
        ? l10n.reminderPedalSnack
        : l10n.reminderLeverSnack;

    // OK button: bold + larger; light mode uses muted white (softer against
    // the inverted bg), dark mode the inTune accent.
    final light = theme.brightness == Brightness.light;
    final contentColor = _snackContentColor(theme);
    final okColor = light ? theme.bg.withValues(alpha: 0.75) : theme.inTune;

    final reminder = messenger.showSnackBar(
      _floatingSnackBar(
        theme,
        dismissDirection: DismissDirection.none,
        duration: const Duration(days: 365),
        content: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: messenger.hideCurrentSnackBar,
          child: Row(
            children: [
              Expanded(
                child: Text(text, style: theme.sans(16, color: contentColor)),
              ),
              const SizedBox(width: 16),
              Semantics(
                button: true,
                label: l10n.reminderDismissBtn,
                child: Text(
                  l10n.reminderDismissBtn,
                  style: theme.sans(18,
                      weight: FontWeight.w700, color: okColor),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    _reminder = reminder;
    // A replaced reminder closes after its successor shows: only clear the
    // field if it still points at this one.
    reminder.closed.then((_) {
      if (identical(_reminder, reminder)) _reminder = null;
    });
  }

  // One look for every floating snackbar on this screen (tuning reminder,
  // trouble nudge, volume-off alert). Light themes: inverted (textPrimary bg).
  // Dark themes: surfaceHi bg with an inTune border ring.
  Color _snackContentColor(TunerThemeData theme) =>
      theme.brightness == Brightness.light ? theme.bg : theme.textPrimary;

  SnackBar _floatingSnackBar(
    TunerThemeData theme, {
    required Widget content,
    required Duration duration,
    DismissDirection dismissDirection = DismissDirection.down,
  }) {
    final light = theme.brightness == Brightness.light;
    return SnackBar(
      backgroundColor: light ? theme.textPrimary : theme.surfaceHi,
      behavior: SnackBarBehavior.floating,
      dismissDirection: dismissDirection,
      shape: RoundedRectangleBorder(
        borderRadius: const BorderRadius.all(Radius.circular(10)),
        side: light
            ? BorderSide.none
            : BorderSide(color: theme.inTune, width: 1.5),
      ),
      duration: duration,
      content: content,
    );
  }

  // Tapping a string in reference mode (or any time in the device layout)
  // plays it; with the media volume at zero the user hears nothing and
  // assumes the app is broken. Say so.
  // A tap while the alert is already up leaves it alone (no flicker on
  // repeated taps). It replaces the tuning reminder for its 4 s and then puts
  // the reminder back if it still applies.
  bool _volumeAlertShown = false;

  Future<void> _warnIfVolumeOff() async {
    final muted = await ref.read(tunerProvider.notifier).isOutputMuted();
    // The platform call is async: the user may have left reference mode or
    // changed theme meanwhile.
    if (!muted || !mounted || _volumeAlertShown) return;
    if (ref.read(tunerProvider).tunerMode != TunerMode.reference &&
        !ref.read(layoutProvider).isDevice) {
      return;
    }
    final theme = ref.read(tunerThemeProvider);
    final l10n = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);
    final hadReminder = _reminderShowing;
    messenger.hideCurrentSnackBar();
    final contentColor = _snackContentColor(theme);

    _volumeAlertShown = true;
    messenger
        .showSnackBar(
          _floatingSnackBar(
            theme,
            duration: const Duration(seconds: 4),
            content: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: messenger.hideCurrentSnackBar,
              child: Row(
                children: [
                  Icon(Icons.volume_off, size: 22, color: contentColor),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(l10n.volumeOffSnack,
                        style: theme.sans(16, color: contentColor)),
                  ),
                ],
              ),
            ),
          ),
        )
        .closed
        .then((_) {
      _volumeAlertShown = false;
      if (!hadReminder || !mounted || _reminderShowing) return;
      final tuner = ref.read(tunerProvider);
      if (tuner.isListening &&
          tuner.showTuningReminder &&
          tuner.selectedHarp != null) {
        _showTuningReminderSnackBar(
            tuner.selectedHarp!, ref.read(tunerThemeProvider));
      }
    });
  }

  // Shown when a tuning session ends without ever locking a note. Offers a
  // one-tap path into the feedback dialog (trigger: failedSession).
  void _showTroubleNudge(TunerThemeData theme) {
    final l10n = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();

    final Color contentColor = _snackContentColor(theme);
    final Color actionColor = theme.inTune;

    messenger.showSnackBar(
      _floatingSnackBar(
        theme,
        duration: const Duration(seconds: 8),
        content: Row(
          children: [
            Expanded(
              child: Text(l10n.feedbackTroubleTitle,
                  style: theme.sans(16, color: contentColor)),
            ),
            const SizedBox(width: 16),
            Semantics(
              button: true,
              label: l10n.feedbackTroubleBtn,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () {
                  messenger.hideCurrentSnackBar();
                  showFeedbackDialog(context, FeedbackTrigger.failedSession);
                },
                child: Text(
                  l10n.feedbackTroubleBtn,
                  style: theme.sans(18,
                      weight: FontWeight.w700, color: actionColor),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  HarpStringModel? _closestString(
      List<HarpStringModel> strings, double? hz, int a4Hz) {
    if (hz == null || strings.isEmpty) return null;
    HarpStringModel? best;
    double bestCents = double.infinity;
    for (final s in strings) {
      final diff =
          (1200 * log(hz / s.frequencyAt(a4Hz.toDouble())) / ln2).abs();
      if (diff < bestCents) {
        bestCents = diff;
        best = s;
      }
    }
    return best;
  }

  Future<void> _showSettings(BuildContext context, {SettingsSection? focus}) {
    return showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => _SettingsSheet(focus: focus),
    );
  }

  // One alert at a time, all in the same card: icon for the problem, what
  // happened, how to fix it, and a button that does the fix. Permission
  // comes first: nothing else can work until it's granted.
  Widget _micAlert(
      TunerState tuner, AppLocalizations l10n, TunerThemeData theme) {
    if (tuner.permissionDenied) {
      return MicAlertBanner(
        icon: Icons.mic_off_rounded,
        title: l10n.errorMicDeniedTitle,
        message: l10n.errorMicDeniedMsg,
        actionLabel: l10n.errorMicDeniedBtn,
        onAction: openAppSettings,
        theme: theme,
      );
    }
    final busy = tuner.micError == MicErrorKind.busy;
    return MicAlertBanner(
      // A call is the usual reason iOS/Android won't hand over the mic.
      icon: busy ? Icons.phone_in_talk_rounded : Icons.warning_amber_rounded,
      title: busy ? l10n.errorMicBusyTitle : l10n.errorMicStartFailedTitle,
      message: busy ? l10n.errorMicBusyMsg : l10n.errorMicStartFailedMsg,
      actionLabel: l10n.errorMicRetryBtn,
      onAction: () => ref.read(tunerProvider.notifier).startListening(),
      theme: theme,
    );
  }

  @override
  Widget build(BuildContext context) {
    final tuner = ref.watch(tunerProvider);
    final theme = ref.watch(tunerThemeProvider);

    ref.listen<TunerState>(tunerProvider, (prev, next) {
      _tuningAnalytics.observe(prev, next);
      if ((next.usageStatsNoticeDue && !(prev?.usageStatsNoticeDue ?? false)) ||
          (next.instrumentQuestionDue &&
              !(prev?.instrumentQuestionDue ?? false))) {
        _showNextNotice();
      }
      final startedListening = !(prev?.isListening ?? false) && next.isListening;
      final stoppedListening = (prev?.isListening ?? false) && !next.isListening;
      final harpChangedWhileListening = next.isListening &&
          prev?.selectedHarp != next.selectedHarp &&
          next.selectedHarp != null;
      final reminderTurnedOff =
          (prev?.showTuningReminder ?? true) && !next.showTuningReminder;
      final reminderTurnedOn =
          !(prev?.showTuningReminder ?? true) && next.showTuningReminder;
      if ((startedListening || harpChangedWhileListening || reminderTurnedOn) &&
          next.showTuningReminder &&
          next.selectedHarp != null) {
        _showTuningReminderSnackBar(next.selectedHarp!, theme);
      } else if (_reminderShowing &&
          (stoppedListening || (reminderTurnedOff && next.isListening))) {
        ScaffoldMessenger.of(context).hideCurrentSnackBar();
      }

      // The device layout has no modes: keep it in auto.
      if (ref.read(layoutProvider).isDevice &&
          next.tunerMode == TunerMode.reference) {
        _leaveReferenceMode();
      }

      // ── Failed-session feedback nudge ──────────────────────────────────
      if (startedListening) {
        // Lets the dashboard split tuning sessions by look.
        AnalyticsService.instance
            .setUserProperty('theme', ref.read(tunerThemeProvider).id);
        AnalyticsService.instance
            .setUserProperty('layout', ref.read(layoutProvider).layout.name);
        // New on 2.0.0+ or upgraded from 1.x: splits layout use by group.
        AnalyticsService.instance.setUserProperty(
            'install_cohort', ref.read(layoutProvider).cohort.param);
        _sessionStart = DateTime.now();
        _lockedThisSession = false;
      }
      // Any real pitch lock this session disqualifies the "trouble" nudge.
      if (next.isListening && next.detectedHz != null) {
        _lockedThisSession = true;
      }
      if (stoppedListening &&
          !_lockedThisSession &&
          !_troubleNudgeShown &&
          FeedbackService.instance.isAvailable &&
          _sessionStart != null &&
          DateTime.now().difference(_sessionStart!) >= _minSessionForNudge) {
        _troubleNudgeShown = true;
        AnalyticsService.instance.log('feedback_prompt_shown');
        _showTroubleNudge(theme);
      }
    });

    ref.listen<LayoutState>(layoutProvider, (prev, next) {
      if (next.offerDue && !(prev?.offerDue ?? false)) _showNextNotice();
      if (next.isDevice &&
          !(prev?.isDevice ?? false) &&
          ref.read(tunerProvider).tunerMode == TunerMode.reference) {
        _leaveReferenceMode();
      }
    });

    ref.listen<TunerThemeData>(tunerThemeProvider, (_, nextTheme) {
      final tuner = ref.read(tunerProvider);
      if (tuner.isListening &&
          tuner.showTuningReminder &&
          tuner.selectedHarp != null) {
        _showTuningReminderSnackBar(tuner.selectedHarp!, nextTheme);
      }
    });

    final harpStrings = tuner.selectedHarp != null
        ? HarpPresets.stringsFor(tuner.selectedHarp!,
            leverStringCount: tuner.leverStringCount,
            leverTopIndex: tuner.leverTopIndex)
        : <HarpStringModel>[];

    // In reference mode the active string is the pinned reference string;
    // in auto mode it is the closest detected string.
    final isReference = tuner.tunerMode == TunerMode.reference;
    final activeString = isReference
        ? tuner.referenceString
        : _closestString(harpStrings, tuner.detectedHz, tuner.a4Hz);

    // The note name shown on the gauge always matches the active string.
    final noteName = tuner.closestNoteName;
    // Octave number for the gauge. With a harp: none by default (the rail
    // already names the string, e.g. 3A♭), or the string's chromatic octave
    // when the user turned on Show scientific octave. With no instrument the
    // note name already ends in its chromatic octave ("A4"), so nothing is
    // passed.
    int? noteOctave;
    if (tuner.showScientificOctave) {
      for (final s in harpStrings) {
        if (s.label == noteName) {
          noteOctave = s.octave;
          break;
        }
      }
    }

    if (ref.watch(layoutProvider).isDevice) {
      return _buildDevice(
          tuner, theme, harpStrings, activeString, noteName, noteOctave);
    }

    return Scaffold(
      backgroundColor: theme.bg,
      body: ThemedPageBackground(
        theme: theme,
        child: SafeArea(
        child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // ── Current-settings mini cards (tap → jump into settings) ────
              SettingsDisplay(
                onTap: (section) =>
                    _showSettings(context, focus: section),
              ),

              // ── Nav bar: mode toggle (left) + settings (right) ────────────
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                child: Row(
                  children: [
                    // Mode toggle — only shown when a harp is selected
                    if (tuner.selectedHarp != null)
                      ModeToggle(
                        mode: tuner.tunerMode,
                        onChanged: (m) =>
                            ref.read(tunerProvider.notifier).setTunerMode(m),
                        theme: theme,
                      ),
                    const Spacer(),
                    // Settings pill
                    Material(
                      color: theme.surfaceHi,
                      shape: _pillShape(theme),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(20),
                        onTap: () => _showSettings(context),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 10),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.tune_rounded,
                                  size: 18, color: theme.textSecondary),
                              const SizedBox(width: 6),
                              Text(
                                AppLocalizations.of(context)!.settingsTitle,
                                style: theme.sans(14,
                                    weight: FontWeight.w600,
                                    color: theme.textSecondary),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    // Feedback button — always-visible entry point into the
                    // feedback dialog (icon-only: the label varies by locale).
                    if (FeedbackService.instance.isAvailable) ...[
                      const SizedBox(width: 8),
                      Semantics(
                        button: true,
                        label: AppLocalizations.of(context)!.settingsFeedbackRow,
                        child: Material(
                          color: theme.surfaceHi,
                          shape: _pillShape(theme),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(20),
                            onTap: () => showFeedbackDialog(
                                context, FeedbackTrigger.mainScreen),
                            child: Padding(
                              padding: const EdgeInsets.all(10),
                              child: Icon(Icons.feedback_outlined,
                                  size: 18, color: theme.textSecondary),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),

              // ── Gauge + readout ────────────────────────────────────────────
              Expanded(
                child: TunerGauge(
                  cents: tuner.cents,
                  noteName: noteName,
                  octave: noteOctave,
                  isListening: tuner.isListening,
                  isStale: tuner.isStale,
                  theme: theme,
                ),
              ),

              // ── String visualizer ──────────────────────────────────────────
              if (tuner.selectedHarp != null) ...[
                const SizedBox(height: 10),
                StringVisualizer(
                  strings: harpStrings,
                  activeString: activeString,
                  onTap: isReference
                      ? (s) {
                          ref
                              .read(tunerProvider.notifier)
                              .playReferenceString(s);
                          _warnIfVolumeOff();
                        }
                      : null,
                  theme: theme,
                ),
              ],

              // ── Listen button ──────────────────────────────────────────────
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: _ListenButton(
                  isListening: tuner.isListening,
                  controller: _listenBtnCtrl,
                  onTap: () =>
                      ref.read(tunerProvider.notifier).toggleListening(),
                  theme: theme,
                ),
              ),

              // ── Mic alert (permission off, mic busy, mic failed) ───────────
              if (tuner.permissionDenied || tuner.micError != null) ...[
                const SizedBox(height: 12),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: _micAlert(tuner, AppLocalizations.of(context)!, theme),
                ),
              ],

              const SizedBox(height: 16),
            ],
        ),
      ),
      ),
    );
  }
}

extension on _TunerScreenState {
  // The device layout: the whole tuner as one handheld case. Settings open
  // from the settings key, or at their section from the instrument / A4 keys.
  Widget _buildDevice(
    TunerState tuner,
    TunerThemeData theme,
    List<HarpStringModel> harpStrings,
    HarpStringModel? activeString,
    String? noteName,
    int? noteOctave,
  ) {
    final notifier = ref.read(tunerProvider.notifier);
    // No modes here: the rail lights the tapped string while its tone
    // sounds, otherwise the nearest detected string.
    final tapped = _tappedString != null &&
            tuner.detectedHz == null &&
            harpStrings.contains(_tappedString)
        ? _tappedString
        : null;
    return Scaffold(
      backgroundColor: theme.bg,
      body: ThemedPageBackground(
        theme: theme,
        child: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: DeviceTuner(
                    cents: tuner.cents,
                    noteName: noteName,
                    octave: noteOctave,
                    isListening: tuner.isListening,
                    isStale: tuner.isStale,
                    harp: tuner.selectedHarp,
                    leverStringCount: tuner.leverStringCount,
                    a4Hz: tuner.a4Hz,
                    strings: harpStrings,
                    activeString: tapped ?? activeString,
                    // A tapped string is under the finger: don't slide it
                    // away. A detected one may be anywhere: centre it.
                    centreActiveString: tapped == null,
                    onStringTap: _onDeviceStringTap,
                    onListen: notifier.toggleListening,
                    onSettings: () => _showSettings(context),
                    onSettingsSection: (section) =>
                        _showSettings(context, focus: section),
                    highlightInstrument: _pointAtInstrument,
                    theme: theme,
                  ),
                ),
              ),
              if (tuner.permissionDenied || tuner.micError != null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 4, 24, 12),
                  child:
                      _micAlert(tuner, AppLocalizations.of(context)!, theme),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

// Nav-bar pills share the mode toggle's border (gold on wood themes).
ShapeBorder _pillShape(TunerThemeData theme) => RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(20),
      side: theme.chipBorder,
    );

// ── Harp type localization helpers ────────────────────────────────────────────

String _harpName(HarpType type, AppLocalizations l10n) {
  switch (type) {
    case HarpType.leverHarp: return l10n.harpTypeLeverHarp;
    case HarpType.pedalHarp: return l10n.harpTypePedalHarp;
  }
}

String _harpSubtitle(HarpType type, AppLocalizations l10n,
    {int leverStringCount = 34, int? leverTopIndex}) {
  switch (type) {
    case HarpType.leverHarp:
      final strings =
          HarpPresets.leverHarp(leverStringCount, topIndex: leverTopIndex);
      return l10n.harpTypeLeverHarpSubtitleFmt(
          strings.length, strings.first.label, strings.last.label);
    case HarpType.pedalHarp: return l10n.harpTypePedalHarpSubtitle;
  }
}

// ── Settings bottom sheet ─────────────────────────────────────────────────────

class _SettingsSheet extends ConsumerStatefulWidget {
  final SettingsSection? focus;
  const _SettingsSheet({this.focus});

  @override
  ConsumerState<_SettingsSheet> createState() => _SettingsSheetState();
}

class _SettingsSheetState extends ConsumerState<_SettingsSheet> {
  final _instrumentKey = GlobalKey();
  final _a4Key = GlobalKey();
  final _stringCountKey = GlobalKey();
  final _usageStatsKey = GlobalKey();
  SettingsSection? _pulseSection;

  @override
  void initState() {
    super.initState();
    if (widget.focus != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _scrollToAndPulse(widget.focus!);
      });
    }
  }

  GlobalKey _keyFor(SettingsSection section) {
    switch (section) {
      case SettingsSection.instrument:
        return _instrumentKey;
      case SettingsSection.a4:
        return _a4Key;
      case SettingsSection.stringCount:
        return _stringCountKey;
      case SettingsSection.usageStats:
        return _usageStatsKey;
    }
  }

  Future<void> _scrollToAndPulse(SettingsSection section) async {
    final ctx = _keyFor(section).currentContext;
    if (ctx != null) {
      await Scrollable.ensureVisible(
        ctx,
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOutCubic,
        alignment: 0.15,
      );
    }
    if (!mounted) return;
    setState(() => _pulseSection = section);
  }

  // Sheet content padding is applied per-child so pulse backgrounds can
  // still span the full sheet width.
  Widget _hPad(Widget child) =>
      Padding(padding: const EdgeInsets.symmetric(horizontal: 24), child: child);

  Widget _pulseWrap(SettingsSection section, TunerThemeData theme, Widget child) {
    if (_pulseSection != section) return child;
    // Dark rims are low-chroma gray on near-black — fades to invisible fast.
    // Use a white surface-tint with linear decay so the peak actually holds.
    final isDark = theme.brightness == Brightness.dark;
    final peak = isDark
        ? Colors.white.withValues(alpha: 0.14)
        : theme.surfaceRim.withValues(alpha: 0.55);
    return TweenAnimationBuilder<double>(
      key: ValueKey('pulse-$section'),
      tween: Tween(begin: 1.0, end: 0.0),
      duration: Duration(milliseconds: isDark ? 2400 : 1400),
      curve: isDark ? Curves.linear : Curves.easeOutCubic,
      builder: (context, t, c) => ColoredBox(
        color: Color.lerp(Colors.transparent, peak, t)!,
        child: c,
      ),
      child: child,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final tuner = ref.watch(tunerProvider);
    final theme = ref.watch(tunerThemeProvider);
    final currentLocale = ref.watch(localeProvider);
    final animDuration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 200);
    final mq = MediaQuery.of(context);
    final bottomPad = mq.viewInsets.bottom + mq.padding.bottom;

    final wood = theme.wood;
    const sheetRadius = BorderRadius.vertical(top: Radius.circular(24));

    final sheet = Container(
      // Wood themes paint the grain card behind this; the gold top edge sits
      // on top of it.
      decoration: BoxDecoration(
        color: wood == null ? theme.surface : null,
        borderRadius: sheetRadius,
        border: Border(
          top: BorderSide(
            color: wood?.gold ?? theme.surfaceRim,
            width: 1.5,
          ),
        ),
      ),
      padding: EdgeInsets.fromLTRB(0, 12, 0, 24 + bottomPad),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.72,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
          // drag handle
          Center(
            child: Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: (wood?.gold ?? theme.surfaceRim).withValues(alpha: 0.7),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 20),

          _hPad(Text(l10n.settingsTitle, style: theme.sans(22, weight: FontWeight.w600))),
          const SizedBox(height: 24),

          // ── Layout ────────────────────────────────────────────────────────
          // First thing in the sheet, as two pictures: whoever opens
          // Settings from either layout sees the other one and can go back
          // with one tap. Only for installs that came from 1.x: a new
          // install only knows the device layout.
          if (ref.watch(layoutProvider).canPickLayout) ...[
            _hPad(_SectionHeader(label: l10n.settingsLayoutLabel, icon: Icons.space_dashboard_outlined, theme: theme)),
            const SizedBox(height: 12),
            _hPad(_LayoutPickerRow(
              current: ref.watch(layoutProvider).layout,
              onSelect: (layout) =>
                  ref.read(layoutProvider.notifier).setLayout(layout),
              theme: theme,
              animDuration: animDuration,
            )),

            const SizedBox(height: 20),
            Divider(color: theme.surfaceRim, height: 1),
            const SizedBox(height: 20),
          ],


          // ── Instrument ────────────────────────────────────────────────────
          _pulseWrap(
            SettingsSection.instrument,
            theme,
            _hPad(Column(
              key: _instrumentKey,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _SectionHeader(label: l10n.settingsInstrumentLabel, icon: Icons.piano_rounded, theme: theme),
                const SizedBox(height: 4),
                _InstrumentRow(
                  label: l10n.settingsInstrumentNone,
                  selected: tuner.selectedHarp == null,
                  onTap: () =>
                      ref.read(tunerProvider.notifier).setSelectedHarp(null),
                  theme: theme,
                ),
                for (final type in HarpType.values) ...[
                  _InstrumentRow(
                    label: _harpName(type, l10n),
                    subtitle: _harpSubtitle(type, l10n,
                        leverStringCount: tuner.leverStringCount,
                        leverTopIndex: tuner.leverTopIndex),
                    selected: tuner.selectedHarp == type,
                    onTap: () =>
                        ref.read(tunerProvider.notifier).setSelectedHarp(type),
                    theme: theme,
                  ),
                  if (type == HarpType.leverHarp &&
                      tuner.selectedHarp == HarpType.leverHarp)
                    _pulseWrap(
                      SettingsSection.stringCount,
                      theme,
                      _LeverStringCountRow(
                        key: _stringCountKey,
                        count: tuner.leverStringCount,
                        onChanged: (v) => ref
                            .read(tunerProvider.notifier)
                            .setLeverStringCount(v),
                        theme: theme,
                      ),
                    ),
                  if (type == HarpType.leverHarp &&
                      tuner.selectedHarp == HarpType.leverHarp)
                    _LeverRangeRow(
                      count: tuner.leverStringCount,
                      topIndex: tuner.leverTopIndex,
                      onChanged: (bottom, top) => ref
                          .read(tunerProvider.notifier)
                          .setLeverRange(bottom, top),
                      theme: theme,
                    ),
                ],
              ],
            )),
          ),

          if (tuner.selectedHarp != null) ...[
            _hPad(_SheetSwitchRow(
              label: l10n.settingsShowReminderToggle,
              subtitle: l10n.settingsShowReminderToggleHint,
              value: tuner.showTuningReminder,
              onToggle: () => ref
                  .read(tunerProvider.notifier)
                  .toggleShowTuningReminder(),
              theme: theme,
              animDuration: animDuration,
            )),
          ],

          const SizedBox(height: 20),
          Divider(color: theme.surfaceRim, height: 1),
          const SizedBox(height: 20),

          // ── Note display + A4 calibration ────────────────────────────────
          _hPad(_SectionHeader(label: l10n.settingsNoteDisplayLabel, icon: Icons.music_note_rounded, theme: theme)),
          const SizedBox(height: 12),
          _hPad(_SheetSwitchRow(
            label: l10n.settingsAlwaysShowFlatsToggle,
            subtitle: l10n.settingsAlwaysShowFlatsHint,
            // Harps are conventionally notated in flats — when a harp is
            // selected, the displayed note must match the string visualizer
            // (which uses flats), so the user can't toggle this off.
            value: tuner.selectedHarp != null ? true : tuner.preferFlats,
            disabled: tuner.selectedHarp != null,
            onToggle: () => ref.read(tunerProvider.notifier).togglePreferFlats(),
            theme: theme,
            animDuration: animDuration,
          )),
          _hPad(_SheetSwitchRow(
            label: l10n.settingsShowScientificOctaveToggle,
            subtitle: l10n.settingsShowScientificOctaveHint,
            // Only a choice with a harp (off by default). With no instrument
            // the gauge always shows the scientific octave, so the locked
            // switch shows on — like Always show flats, which shows on with a
            // harp.
            value: tuner.selectedHarp == null ? true : tuner.showScientificOctave,
            disabled: tuner.selectedHarp == null,
            onToggle: () =>
                ref.read(tunerProvider.notifier).toggleShowScientificOctave(),
            theme: theme,
            animDuration: animDuration,
          )),
          _pulseWrap(
            SettingsSection.a4,
            theme,
            _hPad(_A4StepperRow(
              key: _a4Key,
              a4Hz: tuner.a4Hz,
              onDecrement: () =>
                  ref.read(tunerProvider.notifier).setA4Hz(tuner.a4Hz - 1),
              onIncrement: () =>
                  ref.read(tunerProvider.notifier).setA4Hz(tuner.a4Hz + 1),
              onReset: tuner.a4Hz != 440
                  ? () => ref.read(tunerProvider.notifier).setA4Hz(440)
                  : null,
              theme: theme,
            )),
          ),

          const SizedBox(height: 20),
          Divider(color: theme.surfaceRim, height: 1),
          const SizedBox(height: 20),

          // ── Appearance ────────────────────────────────────────────────────
          _hPad(_SectionHeader(label: l10n.settingsThemeLabel, icon: Icons.palette_outlined, theme: theme)),
          const SizedBox(height: 4),
          _hPad(_SheetSwitchRow(
            label: l10n.settingsDarkModeToggle,
            value: theme.brightness == Brightness.dark,
            onToggle: () =>
                ref.read(tunerThemeProvider.notifier).toggleDarkMode(),
            theme: theme,
            animDuration: animDuration,
          )),
          const SizedBox(height: 8),
          _hPad(_ThemePickerRow(
            currentTheme: theme,
            onSelect: (t) =>
                ref.read(tunerThemeProvider.notifier).setTheme(t),
          )),

          const SizedBox(height: 20),
          Divider(color: theme.surfaceRim, height: 1),
          const SizedBox(height: 20),

          // ── Language ──────────────────────────────────────────────────────
          _hPad(_SectionHeader(label: l10n.settingsLanguageLabel, icon: Icons.language_rounded, theme: theme)),
          const SizedBox(height: 4),
          _hPad(_LanguageDropdownRow(
            languages: _languages,
            currentLocale: currentLocale,
            onSelect: (locale) =>
                ref.read(localeProvider.notifier).setLocale(locale),
            theme: theme,
          )),

          // ── Feedback ──────────────────────────────────────────────────────
          // Hidden until a Firebase project is wired up (flutterfire configure).
          if (FeedbackService.instance.isAvailable) ...[
            const SizedBox(height: 20),
            Divider(color: theme.surfaceRim, height: 1),
            const SizedBox(height: 12),
            _hPad(_FeedbackRow(
              label: l10n.settingsFeedbackRow,
              subtitle: l10n.settingsFeedbackRowHint,
              theme: theme,
              onTap: () {
                // Close the sheet, then open the dialog on the screen's
                // navigator (still valid after the pop).
                final navigator = Navigator.of(context);
                navigator.pop();
                showFeedbackDialog(navigator.context, FeedbackTrigger.settings);
              },
            )),
            // Usage analytics shares the Firebase app, so it lives (and
            // hides) with feedback.
            // The first-launch notice's "Go to Settings" lands here.
            _pulseWrap(
              SettingsSection.usageStats,
              theme,
              _hPad(KeyedSubtree(
                key: _usageStatsKey,
                child: _SheetSwitchRow(
                  label: l10n.settingsShareUsageStats,
                  subtitle: l10n.settingsShareUsageStatsHint,
                  value: tuner.shareUsageStats,
                  onToggle: () =>
                      ref.read(tunerProvider.notifier).toggleShareUsageStats(
                            source: widget.focus == SettingsSection.usageStats
                                ? UsageStatsOffSource.notice
                                : UsageStatsOffSource.settings,
                          ),
                  theme: theme,
                  animDuration: animDuration,
                ),
              )),
            ),
          ],
          const SizedBox(height: 8),
          ],
        ),
      ),
      ),
    );

    if (wood == null) return sheet;
    return WoodSurface(
      color: theme.surface,
      dark: wood.darkGrain,
      borderRadius: sheetRadius,
      child: sheet,
    );
  }
}

// A tappable row that opens the feedback dialog (label + subtitle, chevron).
class _FeedbackRow extends StatelessWidget {
  final String label;
  final String subtitle;
  final VoidCallback onTap;
  final TunerThemeData theme;

  const _FeedbackRow({
    required this.label,
    required this.subtitle,
    required this.onTap,
    required this.theme,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 14),
          child: Row(
            children: [
              Icon(Icons.chat_bubble_outline_rounded,
                  size: 20, color: theme.textSecondary),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(label,
                        style: theme.sans(16,
                            weight: FontWeight.w600, color: theme.textPrimary)),
                    const SizedBox(height: 2),
                    Text(subtitle,
                        style: theme.sans(16, color: theme.textSecondary)),
                  ],
                ),
              ),
              const SizedBox(width: 16),
              Icon(Icons.chevron_right_rounded,
                  size: 22, color: theme.textDim),
            ],
          ),
        ),
      ),
    );
  }
}

// A row with a label + custom toggle switch on the right
class _SheetSwitchRow extends StatelessWidget {
  final String label;
  final String? subtitle;
  final bool value;
  final VoidCallback onToggle;
  final TunerThemeData theme;
  final Duration animDuration;
  final bool disabled;

  const _SheetSwitchRow({
    required this.label,
    this.subtitle,
    required this.value,
    required this.onToggle,
    required this.theme,
    required this.animDuration,
    this.disabled = false,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: label,
      toggled: value,
      enabled: !disabled,
      child: GestureDetector(
        onTap: disabled ? null : onToggle,
        behavior: HitTestBehavior.opaque,
        child: Opacity(
          opacity: disabled ? 0.4 : 1.0,
          child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 14),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(label,
                        style: theme.sans(16,
                            weight: FontWeight.w600,
                            color: theme.textPrimary)),
                    if (subtitle != null) ...[
                      const SizedBox(height: 2),
                      NoteText(subtitle!,
                          style: theme.sans(16, color: theme.textSecondary)),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 16),
              AnimatedContainer(
                duration: animDuration,
                width: 50,
                height: 28,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  color: value
                      ? theme.inTune.withValues(alpha: 0.25)
                      : theme.surfaceHi,
                  border: Border.all(
                    color: value
                        ? theme.inTune.withValues(alpha: 0.55)
                        : theme.surfaceRim,
                    width: 1,
                  ),
                ),
                child: AnimatedAlign(
                  duration: animDuration,
                  alignment:
                      value ? Alignment.centerRight : Alignment.centerLeft,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 3),
                    child: AnimatedContainer(
                      duration: animDuration,
                      width: 20,
                      height: 20,
                      // Wood themes: an "on" thumb is gold leaf.
                      decoration: theme.isWood
                          ? BoxDecoration(
                              shape: BoxShape.circle,
                              color: value ? null : theme.textSecondary,
                              gradient:
                                  value ? WoodMaterials.goldGradient : null,
                            )
                          : BoxDecoration(
                              shape: BoxShape.circle,
                              color:
                                  value ? theme.inTune : theme.textSecondary,
                            ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        ),
      ),
    );
  }
}

// ── Listen button ─────────────────────────────────────────────────────────────

class _ListenButton extends StatelessWidget {
  final bool isListening;
  final AnimationController controller;
  final VoidCallback onTap;
  final TunerThemeData theme;

  const _ListenButton({
    required this.isListening,
    required this.controller,
    required this.onTap,
    required this.theme,
  });

  static const _radius = BorderRadius.all(Radius.circular(18));

  // Idle ↔ listening runs on its own 200ms tween, retargeted only when
  // isListening flips. The listening pulse (controller) is applied directly
  // on top. Don't feed the pulse into an AnimatedContainer: its target then
  // changes every frame, the implicit tween restarts every frame, and a
  // 200ms change crawls out over about a second. Tapping Start/Stop a few
  // times left the button visibly half-faded.
  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return GestureDetector(
      onTap: onTap,
      child: TweenAnimationBuilder<double>(
        tween: Tween(end: isListening ? 1.0 : 0.0),
        duration:
            reduceMotion ? Duration.zero : const Duration(milliseconds: 200),
        curve: Curves.easeOut,
        builder: (context, t, _) => AnimatedBuilder(
          animation: controller,
          builder: (context, _) =>
              theme.isWood ? _wood(context, t) : _flat(context, t),
        ),
      ),
    );
  }

  Widget _content(BuildContext context, Color fg) {
    final l10n = AppLocalizations.of(context)!;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 14),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            isListening ? Icons.stop_rounded : Icons.mic_rounded,
            size: 28,
            color: fg,
          ),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              isListening ? l10n.tunerStopBtn : l10n.tunerStartBtn,
              style: theme.sans(20, weight: FontWeight.w700, color: fg),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  // Flat themes: an inTune-tinted pill with a pulsing rim while listening.
  Widget _flat(BuildContext context, double t) {
    final idle = BoxDecoration(
      borderRadius: _radius,
      color: theme.surface,
      border: Border.all(color: theme.surfaceRim, width: 1.5),
      boxShadow: [
        BoxShadow(
          color: Colors.black.withValues(alpha: 0.05),
          blurRadius: 8,
          offset: const Offset(0, 2),
        ),
      ],
    );
    final listening = BoxDecoration(
      borderRadius: _radius,
      color: theme.inTune.withValues(alpha: 0.14),
      border: Border.all(
        color: theme.inTune.withValues(alpha: 0.40 + controller.value * 0.20),
        width: 1.5,
      ),
      boxShadow: [
        BoxShadow(
          color: theme.inTune.withValues(alpha: 0.12 + controller.value * 0.14),
          blurRadius: 20,
          spreadRadius: 2,
        ),
      ],
    );
    return DecoratedBox(
      decoration: BoxDecoration.lerp(idle, listening, t)!,
      child: _content(
          context, Color.lerp(theme.textSecondary, theme.inTune, t)!),
    );
  }

  // Wood themes: a gilt-rimmed card when idle; gold leaf while listening.
  // The gold is its own opaque layer faded in on top of the card. Lerping
  // the gradient itself would pass through a see-through, washed-out gold.
  Widget _wood(BuildContext context, double t) {
    return Stack(
      children: [
        Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: _radius,
              color: theme.surface,
              border: Border.all(color: WoodMaterials.goldRim, width: 1.5),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.08),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
          ),
        ),
        if (t > 0)
          Positioned.fill(
            child: Opacity(
              opacity: t,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: _radius,
                  gradient: WoodMaterials.goldGradient,
                  border:
                      Border.all(color: WoodMaterials.goldHighlight, width: 1),
                  boxShadow: [
                    BoxShadow(
                      color: WoodMaterials.goldShadow.withValues(
                          alpha: 0.30 + controller.value * 0.15),
                      blurRadius: 18,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                // 1px inner highlight along the top of the raised gold,
                // inset past the rounded corners.
                child: const Align(
                  alignment: Alignment.topCenter,
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(16, 1, 16, 0),
                    child: SizedBox(
                      height: 1,
                      width: double.infinity,
                      child: ColoredBox(color: WoodMaterials.goldSheen),
                    ),
                  ),
                ),
              ),
            ),
          ),
        _content(
          context,
          Color.lerp(theme.textSecondary, WoodMaterials.onGold, t)!,
        ),
      ],
    );
  }
}




// ── A4 calibration stepper ────────────────────────────────────────────────────

class _A4StepperRow extends StatelessWidget {
  final int a4Hz;
  final VoidCallback onDecrement;
  final VoidCallback onIncrement;
  final VoidCallback? onReset;
  final TunerThemeData theme;

  const _A4StepperRow({
    super.key,
    required this.a4Hz,
    required this.onDecrement,
    required this.onIncrement,
    required this.onReset,
    required this.theme,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final atMin = a4Hz <= 430;
    final atMax = a4Hz >= 450;
    final canReset = onReset != null;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Expanded(
            child: Text(
              l10n.settingsA4CalibLabel,
              style: theme.sans(16,
                  weight: FontWeight.w600, color: theme.textPrimary),
              overflow: TextOverflow.ellipsis,
              maxLines: 1,
            ),
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _StepBtn(
                pointRight: false,
                onTap: atMin ? null : onDecrement,
                theme: theme,
              ),
              SizedBox(
                width: 72,
                child: Text(
                  '$a4Hz Hz',
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  style: theme.sans(16, weight: FontWeight.w600),
                ),
              ),
              _StepBtn(
                pointRight: true,
                onTap: atMax ? null : onIncrement,
                theme: theme,
              ),
              Semantics(
                button: true,
                label: l10n.settingsA4CalibStandard,
                child: GestureDetector(
                  onTap: onReset,
                  behavior: HitTestBehavior.opaque,
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 200),
                    child: Icon(
                      Icons.refresh_rounded,
                      key: ValueKey(canReset),
                      size: 20,
                      color: canReset ? theme.inTune : theme.textDim,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _StepBtn extends StatelessWidget {
  final bool pointRight;
  final VoidCallback? onTap;
  final TunerThemeData theme;

  const _StepBtn({required this.pointRight, required this.onTap, required this.theme});

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;
    return Semantics(
      button: true,
      enabled: enabled,
      child: GestureDetector(
      onTap: onTap,
      child: SizedBox(
        width: 36,
        height: 48,
        child: CustomPaint(
          painter: _TrianglePainter(
            pointRight: pointRight,
            color: enabled ? theme.textPrimary : theme.textDim,
          ),
        ),
      ),
      ),
    );
  }
}

class _TrianglePainter extends CustomPainter {
  final bool pointRight;
  final Color color;

  _TrianglePainter({required this.pointRight, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;
    const h = 14.0; // triangle height
    const w = 12.0; // triangle half-width

    final path = Path();
    if (pointRight) {
      path.moveTo(cx + h / 2, cy);
      path.lineTo(cx - h / 2, cy - w);
      path.lineTo(cx - h / 2, cy + w);
    } else {
      path.moveTo(cx - h / 2, cy);
      path.lineTo(cx + h / 2, cy - w);
      path.lineTo(cx + h / 2, cy + w);
    }
    path.close();
    canvas.drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_TrianglePainter old) =>
      old.pointRight != pointRight || old.color != color;
}


// ── Lever string count slider ─────────────────────────────────────────────────

/// Label, slider and value on one line.
class _LeverStringCountRow extends StatelessWidget {
  final int count;
  final ValueChanged<int> onChanged;
  final TunerThemeData theme;

  const _LeverStringCountRow({
    super.key,
    required this.count,
    required this.onChanged,
    required this.theme,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final label = l10n.settingsLeverStringCountLabel;
    return Row(
      children: [
        Flexible(
          flex: 0,
          child: Text(
            label,
            style: theme.sans(16,
                weight: FontWeight.w600, color: theme.textPrimary),
            overflow: TextOverflow.ellipsis,
            maxLines: 1,
          ),
        ),
        Expanded(
          child: SliderTheme(
            data: SliderTheme.of(context).copyWith(
              activeTrackColor: theme.inTune,
              inactiveTrackColor: theme.surfaceRim,
              thumbColor: theme.inTune,
              overlayColor: theme.inTune.withValues(alpha: 0.12),
              trackHeight: 2,
              thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 7),
              overlayShape: const RoundSliderOverlayShape(overlayRadius: 18),
            ),
            child: Slider(
              value: count.toDouble(),
              min: HarpPresets.leverStringMin.toDouble(),
              max: HarpPresets.leverStringMax.toDouble(),
              divisions:
                  HarpPresets.leverStringMax - HarpPresets.leverStringMin,
              semanticFormatterCallback: (v) =>
                  '$label ${l10n.settingsLeverStringCountValue(v.round())}',
              onChanged: (v) => onChanged(v.round()),
            ),
          ),
        ),
        Text(
          l10n.settingsLeverStringCountValue(count),
          style: theme.sans(16, weight: FontWeight.w600, color: theme.inTune),
          maxLines: 1,
        ),
      ],
    );
  }
}

// ── Lever range (lowest – highest string) ─────────────────────────────────────

/// One row: label, then the lowest and highest string, each with ◀ ▶ that
/// move it one diatonic string. The string count follows the span (19–40).
class _LeverRangeRow extends StatelessWidget {
  final int count;
  final int? topIndex;
  final void Function(int bottomIndex, int topIndex) onChanged;
  final TunerThemeData theme;

  const _LeverRangeRow({
    required this.count,
    required this.topIndex,
    required this.onChanged,
    required this.theme,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final (c, top) = HarpPresets.leverRange(count, topIndex);
    final bottom = top - c + 1;
    final pool = HarpPresets.leverPool;
    final canGrow = c < HarpPresets.leverStringMax;
    final canShrink = c > HarpPresets.leverStringMin;
    return Row(
      children: [
        Expanded(
          child: Text(
            l10n.settingsLeverRangeLabel,
            style: theme.sans(16,
                weight: FontWeight.w600, color: theme.textPrimary),
            overflow: TextOverflow.ellipsis,
            maxLines: 1,
          ),
        ),
        _LeverNoteStepper(
          key: const ValueKey('lever-lowest'),
          semanticLabel: l10n.settingsLeverLowestLabel,
          string: pool[bottom],
          onDown: bottom > 0 && canGrow
              ? () => onChanged(bottom - 1, top)
              : null,
          onUp: canShrink ? () => onChanged(bottom + 1, top) : null,
          theme: theme,
        ),
        Text('–', style: theme.sans(16, color: theme.textSecondary)),
        _LeverNoteStepper(
          key: const ValueKey('lever-highest'),
          semanticLabel: l10n.settingsLeverHighestLabel,
          string: pool[top],
          onDown: canShrink ? () => onChanged(bottom, top - 1) : null,
          onUp: top < pool.length - 1 && canGrow
              ? () => onChanged(bottom, top + 1)
              : null,
          theme: theme,
        ),
      ],
    );
  }
}

class _LeverNoteStepper extends StatelessWidget {
  final String semanticLabel;
  final HarpStringModel string;
  final VoidCallback? onDown;
  final VoidCallback? onUp;
  final TunerThemeData theme;

  const _LeverNoteStepper({
    super.key,
    required this.semanticLabel,
    required this.string,
    required this.onDown,
    required this.onUp,
    required this.theme,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _StepBtn(pointRight: false, onTap: onDown, theme: theme),
        SizedBox(
          width: 44,
          child: Semantics(
            label: '$semanticLabel ${string.label}',
            excludeSemantics: true,
            child: NoteText(
              string.label,
              textAlign: TextAlign.center,
              style: theme.sans(16,
                  weight: FontWeight.w600, color: theme.inTune),
            ),
          ),
        ),
        _StepBtn(pointRight: true, onTap: onUp, theme: theme),
      ],
    );
  }
}

// ── Instrument row ────────────────────────────────────────────────────────────

class _InstrumentRow extends StatelessWidget {
  final String label;
  final String? subtitle;
  final bool selected;
  final VoidCallback onTap;
  final TunerThemeData theme;

  const _InstrumentRow({
    required this.label,
    this.subtitle,
    required this.selected,
    required this.onTap,
    required this.theme,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: label,
      selected: selected,
      button: true,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 14),
          child: Row(
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                width: 22,
                height: 22,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: selected
                      ? theme.inTune.withValues(alpha: 0.20)
                      : Colors.transparent,
                  border: Border.all(
                    color: selected ? theme.inTune : theme.surfaceRim,
                    width: 2,
                  ),
                ),
                child: selected
                    ? Center(
                        child: Container(
                          width: 10,
                          height: 10,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: theme.inTune,
                          ),
                        ),
                      )
                    : null,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: theme.sans(
                        16,
                        weight: selected ? FontWeight.w600 : FontWeight.w400,
                        color: selected ? theme.textPrimary : theme.textSecondary,
                      ),
                    ),
                    if (subtitle != null) ...[
                      const SizedBox(height: 2),
                      NoteText(subtitle!,
                          style: theme.sans(14, color: theme.textSecondary)),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Theme picker ──────────────────────────────────────────────────────────────

/// The two layouts side by side, each as a still of its screen with its
/// name under it; the current one is ringed and ticked, like a theme swatch.
class _LayoutPickerRow extends StatelessWidget {
  final TunerLayout current;
  final ValueChanged<TunerLayout> onSelect;
  final TunerThemeData theme;
  final Duration animDuration;

  const _LayoutPickerRow({
    required this.current,
    required this.onSelect,
    required this.theme,
    required this.animDuration,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final (i, layout) in TunerLayout.values.indexed) ...[
          if (i > 0) const SizedBox(width: 12),
          Expanded(
            child: _LayoutTile(
              layout: layout,
              name: switch (layout) {
                TunerLayout.classic => l10n.layoutNameClassic,
                TunerLayout.device => l10n.layoutNameDevice,
              },
              selected: layout == current,
              onTap: () => onSelect(layout),
              theme: theme,
              animDuration: animDuration,
            ),
          ),
        ],
      ],
    );
  }
}

class _LayoutTile extends StatelessWidget {
  final TunerLayout layout;
  final String name;
  final bool selected;
  final VoidCallback onTap;
  final TunerThemeData theme;
  final Duration animDuration;

  const _LayoutTile({
    required this.layout,
    required this.name,
    required this.selected,
    required this.onTap,
    required this.theme,
    required this.animDuration,
  });

  @override
  Widget build(BuildContext context) {
    final accent = theme.inTune;
    final rim = (theme.wood != null ? WoodMaterials.goldRim : theme.surfaceRim)
        .withValues(alpha: 0.6);
    return Semantics(
      label: name,
      selected: selected,
      button: true,
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Column(
          children: [
            AnimatedContainer(
              duration: animDuration,
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: selected ? accent : rim,
                  width: selected ? 2.5 : 1.5,
                ),
                boxShadow: selected
                    ? [
                        BoxShadow(
                          color: accent.withValues(alpha: 0.35),
                          blurRadius: 10,
                          spreadRadius: 1,
                        ),
                      ]
                    : null,
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: LayoutPreview(
                  layout: layout,
                  height: 150,
                  withPage: true,
                ),
              ),
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (selected) ...[
                  Icon(Icons.check_rounded,
                      size: 18,
                      color: theme.wood?.swatchCheck ?? accent),
                  const SizedBox(width: 4),
                ],
                Flexible(
                  child: Text(
                    name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.sans(15,
                        weight: selected ? FontWeight.w700 : FontWeight.w500,
                        color: selected
                            ? theme.textPrimary
                            : theme.textSecondary),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ThemePickerRow extends StatelessWidget {
  final TunerThemeData currentTheme;
  final void Function(TunerThemeData) onSelect;

  const _ThemePickerRow({required this.currentTheme, required this.onSelect});

  @override
  Widget build(BuildContext context) {
    final filtered = TunerThemes.all
        .where((t) => t.brightness == currentTheme.brightness)
        .toList();
    // Wrap, not Row: four 56px swatches overflow a 320dp-wide phone.
    return Wrap(
      spacing: 16,
      runSpacing: 12,
      children: [
        for (final t in filtered)
          _ThemeSwatch(
            swatch: t,
            selected: t.id == currentTheme.id,
            accentColor: currentTheme.inTune,
            checkColor: currentTheme.wood?.swatchCheck ?? currentTheme.inTune,
            labelStyle:
                currentTheme.sans(13, color: currentTheme.textSecondary),
            onTap: () => onSelect(t),
          ),
      ],
    );
  }
}

class _ThemeSwatch extends StatelessWidget {
  final TunerThemeData swatch;
  final bool selected;
  final Color accentColor;
  final Color checkColor;
  final TextStyle labelStyle;
  final VoidCallback onTap;

  const _ThemeSwatch({
    required this.swatch,
    required this.selected,
    required this.accentColor,
    required this.checkColor,
    required this.labelStyle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final animDuration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 200);
    final wood = swatch.wood;

    return Semantics(
      label: swatch.displayName,
      selected: selected,
      button: true,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Column(
          children: [
            AnimatedContainer(
              duration: animDuration,
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: swatch.bg,
                border: Border.all(
                  color: selected
                      ? accentColor
                      : (wood != null ? WoodMaterials.goldRim : swatch.surfaceRim)
                          .withValues(alpha: 0.6),
                  width: selected ? 2.5 : 1.5,
                ),
                boxShadow: selected
                    ? [
                        BoxShadow(
                          color: accentColor.withValues(alpha: 0.35),
                          blurRadius: 10,
                          spreadRadius: 1,
                        )
                      ]
                    : null,
              ),
              // Wood swatches show the theme's page grain. Container insets
              // the child by the border width, so the grain stays inside it.
              child: CustomPaint(
                painter: wood == null
                    ? null
                    : WoodGrainPainter(
                        gradient: woodPageGradient(wood),
                        dark: wood.darkGrain,
                        circle: true,
                      ),
                child: selected
                  ? Center(
                      child: Icon(Icons.check_rounded,
                          size: 22, color: checkColor),
                    )
                  : Center(
                      child: Container(
                        width: 16,
                        height: 16,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: wood != null ? null : swatch.inTune,
                          gradient: wood != null
                              ? WoodMaterials.goldGradient
                              : null,
                          boxShadow: wood != null
                              ? const [WoodMaterials.pinShadow]
                              : null,
                        ),
                      ),
                    ),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              swatch.displayName,
              style: labelStyle.copyWith(
                color: selected ? accentColor : labelStyle.color,
                fontWeight:
                    selected ? FontWeight.w600 : FontWeight.w400,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Language data ─────────────────────────────────────────────────────────────

const _languages = [
  MapEntry(Locale('en'), 'English'),
  MapEntry(Locale('zh', 'TW'), '繁體中文'),
  MapEntry(Locale('de'), 'Deutsch'),
  MapEntry(Locale('fr'), 'Français'),
  MapEntry(Locale('it'), 'Italiano'),
  MapEntry(Locale('es'), 'Español'),
  MapEntry(Locale('nl'), 'Nederlands'),
  MapEntry(Locale('pl'), 'Polski'),
  MapEntry(Locale('cs'), 'Čeština'),
  MapEntry(Locale('sv'), 'Svenska'),
  MapEntry(Locale('ja'), '日本語'),
  MapEntry(Locale('ko'), '한국어'),
  // Latin script: plain Locale('sr') would load Flutter's Cyrillic Material strings.
  MapEntry(Locale.fromSubtags(languageCode: 'sr', scriptCode: 'Latn'), 'Srpski'),
];

// ── Section header ────────────────────────────────────────────────────────────

class _SectionHeader extends StatelessWidget {
  final String label;
  final IconData icon;
  final TunerThemeData theme;

  const _SectionHeader({
    required this.label,
    required this.icon,
    required this.theme,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 14, color: theme.textSecondary),
        const SizedBox(width: 5),
        Text(label,
            style: theme.sans(14,
                weight: FontWeight.w600, color: theme.textSecondary)),
      ],
    );
  }
}

// ── Language dropdown ─────────────────────────────────────────────────────────

class _LanguageDropdownRow extends StatelessWidget {
  final List<MapEntry<Locale, String>> languages;
  final Locale currentLocale;
  final ValueChanged<Locale> onSelect;
  final TunerThemeData theme;

  const _LanguageDropdownRow({
    required this.languages,
    required this.currentLocale,
    required this.onSelect,
    required this.theme,
  });

  @override
  Widget build(BuildContext context) {
    final current = languages.firstWhere(
      (e) =>
          e.key.languageCode == currentLocale.languageCode &&
          (e.key.countryCode ?? '') == (currentLocale.countryCode ?? ''),
      orElse: () => languages.first,
    );

    return Theme(
      data: Theme.of(context).copyWith(
        popupMenuTheme: PopupMenuThemeData(
          color: theme.surfaceHi,
          surfaceTintColor: Colors.transparent,
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12)),
          textStyle: theme.sans(15, color: theme.textPrimary),
          elevation: 4,
        ),
      ),
      child: PopupMenuButton<Locale>(
        onSelected: onSelect,
        offset: const Offset(0, 8),
        itemBuilder: (_) => [
          for (final lang in languages)
            PopupMenuItem<Locale>(
              value: lang.key,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
              child: Row(
                children: [
                  Text(
                    lang.value,
                    style: theme.sans(
                      15,
                      weight: lang.key.languageCode == currentLocale.languageCode
                          ? FontWeight.w600
                          : FontWeight.w400,
                      color: lang.key.languageCode == currentLocale.languageCode
                          ? theme.inTune
                          : theme.textPrimary,
                    ),
                  ),
                  const Spacer(),
                  if (lang.key.languageCode == currentLocale.languageCode &&
                      (lang.key.countryCode ?? '') ==
                          (currentLocale.countryCode ?? ''))
                    Icon(Icons.check_rounded, size: 16, color: theme.inTune),
                ],
              ),
            ),
        ],
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Row(
            children: [
              Text(current.value,
                  style: theme.sans(16, weight: FontWeight.w600)),
              const SizedBox(width: 4),
              Icon(Icons.expand_more_rounded,
                  size: 18, color: theme.textSecondary),
            ],
          ),
        ),
      ),
    );
  }
}
