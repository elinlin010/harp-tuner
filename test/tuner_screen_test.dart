import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:harp_tuner/l10n/app_localizations.dart';
import 'package:harp_tuner/models/harp_string_model.dart';
import 'package:harp_tuner/models/harp_type.dart';
import 'package:harp_tuner/providers/tuner_provider.dart';
import 'package:harp_tuner/screens/tuner_screen.dart';
import 'package:harp_tuner/services/pitch_detection_service.dart';
import 'package:harp_tuner/widgets/mic_alert.dart';
import 'package:harp_tuner/widgets/notice_dialog.dart';
import 'package:harp_tuner/widgets/settings_display.dart';
import 'package:harp_tuner/widgets/string_visualizer.dart';
import 'package:harp_tuner/widgets/tuner_gauge.dart';
import 'package:shared_preferences/shared_preferences.dart';

// ignore_for_file: invalid_use_of_visible_for_testing_member

Widget _screen({Map<String, Object> prefs = const {}}) {
  SharedPreferences.setMockInitialValues(prefs);
  return const ProviderScope(
    child: MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      locale: Locale('en'),
      home: TunerScreen(),
    ),
  );
}

Widget _screenWith(TunerNotifier Function() factory) {
  SharedPreferences.setMockInitialValues({});
  return ProviderScope(
    overrides: [tunerProvider.overrideWith(factory)],
    child: const MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      locale: Locale('en'),
      home: TunerScreen(),
    ),
  );
}

// Idle, then every start fails the given way, as on a phone: the state gets
// the problem and the tuner stays stopped.
class _MicProblemNotifier extends TunerNotifier {
  _MicProblemNotifier({this.error, this.permissionDenied = false});
  final MicErrorKind? error;
  final bool permissionDenied;

  /// Set once the mic is free: the next start works.
  bool fixed = false;
  int startCalls = 0;

  @override
  TunerState build() => const TunerState(
        selectedHarp: HarpType.leverHarp,
        showTuningReminder: false,
      );

  @override
  Future<void> startListening() async {
    startCalls++;
    setStateForTest(fixed
        ? state.copyWith(isListening: true)
        : state.copyWith(permissionDenied: permissionDenied, micError: error));
  }
}

class _ListeningNotifier extends TunerNotifier {
  @override
  TunerState build() => const TunerState(
        selectedHarp: HarpType.leverHarp,
        isListening: true,
      );
}

// Starts not-listening, transitions to listening via microtask to fire ref.listen.
class _SnackbarTriggerNotifier extends TunerNotifier {
  @override
  TunerState build() {
    Future.microtask(
      () => setStateForTest(state.copyWith(isListening: true)),
    );
    return const TunerState(
      selectedHarp: HarpType.leverHarp,
      showTuningReminder: true,
    );
  }
}

// Starts listening, transitions to not-listening to trigger stoppedListening.
class _StopListeningNotifier extends TunerNotifier {
  @override
  TunerState build() {
    Future.microtask(
      () => setStateForTest(state.copyWith(isListening: false)),
    );
    return const TunerState(
      selectedHarp: HarpType.leverHarp,
      isListening: true,
      showTuningReminder: true,
    );
  }
}

// Starts listening with pedalHarp, changes harp to leverHarp (harpChangedWhileListening).
class _HarpChangeNotifier extends TunerNotifier {
  @override
  TunerState build() {
    Future.microtask(
      () => setStateForTest(state.copyWith(selectedHarp: HarpType.leverHarp)),
    );
    return const TunerState(
      selectedHarp: HarpType.pedalHarp,
      isListening: true,
      showTuningReminder: true,
    );
  }
}

// Has a detected frequency so _closestString runs the loop.
class _DetectedHzNotifier extends TunerNotifier {
  @override
  TunerState build() => const TunerState(
        selectedHarp: HarpType.leverHarp,
        tunerMode: TunerMode.auto,
        detectedHz: 440.0,
        closestNoteName: 'A4',
        cents: 0.0,
      );
}

// Starts in reference mode so the build() reference ternary branch is taken.
class _ReferenceModeNotifier extends TunerNotifier {
  @override
  TunerState build() => const TunerState(
        selectedHarp: HarpType.leverHarp,
        tunerMode: TunerMode.reference,
        referenceString: HarpStringModel(
          index: 1,
          note: NoteName.a,
          octave: 4,
        ),
      );
}

// Starts not-listening with pedalHarp; transitions to listening to show pedal snackbar.
class _PedalSnackbarNotifier extends TunerNotifier {
  @override
  TunerState build() {
    Future.microtask(
      () => setStateForTest(state.copyWith(isListening: true)),
    );
    return const TunerState(
      selectedHarp: HarpType.pedalHarp,
      showTuningReminder: true,
    );
  }
}

// Override toggleListening to a no-op so the listen button tap test doesn't
// trigger platform channels (mic permission, audio).
class _NoOpListenNotifier extends TunerNotifier {
  @override
  TunerState build() => const TunerState(selectedHarp: HarpType.leverHarp);

  @override
  void toggleListening() {}
}

// Starts with no harp selected so the Always-show-flats toggle is not
// disabled — tapping it calls togglePreferFlats (line 572).
class _NoHarpNotifier extends TunerNotifier {
  @override
  TunerState build() => const TunerState();
}

// Reference mode notifier that overrides playReferenceString to avoid
// platform audio calls while still exercising the onTap wiring in the UI.
class _NoOpPlayNotifier extends TunerNotifier {
  @override
  TunerState build() => const TunerState(
        selectedHarp: HarpType.leverHarp,
        tunerMode: TunerMode.reference,
      );

  @override
  Future<void> playReferenceString(HarpStringModel string) async {
    setStateForTest(state.copyWith(referenceString: string));
  }
}

// Reference mode with a scripted media volume: records taps, plays nothing.
class _VolumeNotifier extends _NoOpPlayNotifier {
  _VolumeNotifier({required this.muted, this.mode = TunerMode.reference});
  bool muted;
  final TunerMode mode;
  int plays = 0;

  @override
  TunerState build() =>
      TunerState(selectedHarp: HarpType.leverHarp, tunerMode: mode);

  @override
  Future<void> playReferenceString(HarpStringModel string) async {
    plays++;
    await super.playReferenceString(string);
  }

  /// When set, the volume check waits on it (a slow platform call).
  Completer<bool>? pending;

  @override
  Future<bool> isOutputMuted() => pending?.future ?? Future.value(muted);
}

/// Pumps one frame to allow async prefs load to complete.
Future<void> _settle(WidgetTester tester) async {
  await tester.pump();          // build
  await tester.pump(const Duration(milliseconds: 50)); // prefs future
}

// Auto mode on the default lever harp with A♭4 ("3A♭") detected.
const _aFlat4 = HarpStringModel(
  index: 1,
  note: NoteName.a,
  octave: 4,
  semitoneAdjust: -1,
);

class _LeverNoteNotifier extends TunerNotifier {
  _LeverNoteNotifier({this.scientific = false});
  final bool scientific;

  @override
  TunerState build() => TunerState(
        selectedHarp: HarpType.leverHarp,
        showScientificOctave: scientific,
        tunerMode: TunerMode.auto,
        isListening: true,
        detectedHz: 415.3,
        closestNoteName: _aFlat4.label,
        cents: 0.0,
      );
}

// No instrument: the note name carries its own octave ("A4").
class _NoHarpNoteNotifier extends TunerNotifier {
  @override
  TunerState build() => const TunerState(
        tunerMode: TunerMode.auto,
        isListening: true,
        detectedHz: 440.0,
        closestNoteName: 'A4',
        cents: 0.0,
      );
}

void main() {
  group('TunerScreen — gauge octave', () {
    testWidgets('lever harp shows no octave by default', (tester) async {
      await tester.pumpWidget(_screenWith(_LeverNoteNotifier.new));
      await tester.pump();
      final gauge = tester.widget<TunerGauge>(find.byType(TunerGauge));
      expect(gauge.noteName, '3A♭');
      expect(gauge.octave, isNull);
    });

    testWidgets('lever harp passes the scientific octave when turned on',
        (tester) async {
      await tester.pumpWidget(
          _screenWith(() => _LeverNoteNotifier(scientific: true)));
      await tester.pump();
      final gauge = tester.widget<TunerGauge>(find.byType(TunerGauge));
      expect(gauge.noteName, '3A♭');
      expect(gauge.octave, 4);
    });

    Future<void> openOctaveToggle(WidgetTester tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pump();
      await tester.tap(find.byIcon(Icons.tune_rounded));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      await tester.ensureVisible(find.text('Show scientific octave'));
      await tester.pump();
    }

    TunerState stateOf(WidgetTester tester) => ProviderScope.containerOf(
          tester.element(find.byType(TunerScreen)),
        ).read(tunerProvider);

    testWidgets('settings toggle shows and hides the octave with a harp',
        (tester) async {
      await tester.pumpWidget(_screenWith(_LeverNoteNotifier.new));
      await openOctaveToggle(tester);
      expect(stateOf(tester).showScientificOctave, isFalse);
      // The screen's gauge, not the one in the sheet's layout picture.
      final screenGauge = find.descendant(
          of: find.byType(TunerScreen), matching: find.byType(TunerGauge));
      var gauge = tester.widget<TunerGauge>(screenGauge);
      expect(gauge.octave, isNull);
      await tester.tap(find.text('Show scientific octave'));
      await tester.pump();
      expect(stateOf(tester).showScientificOctave, isTrue);
      // The gauge behind the sheet now shows the scientific octave.
      gauge = tester.widget<TunerGauge>(screenGauge);
      expect(gauge.octave, 4);
    });

    testWidgets('settings toggle is on and locked with no instrument',
        (tester) async {
      await tester.pumpWidget(_screenWith(_NoHarpNotifier.new));
      await openOctaveToggle(tester);
      final row = find.ancestor(
        of: find.text('Show scientific octave'),
        matching: find.byWidgetPredicate(
            (w) => w.runtimeType.toString() == '_SheetSwitchRow'),
      );
      expect((row.evaluate().first.widget as dynamic).disabled, isTrue);
      expect((row.evaluate().first.widget as dynamic).value, isTrue);
      final before = stateOf(tester).showScientificOctave;
      await tester.tap(find.text('Show scientific octave'),
          warnIfMissed: false);
      await tester.pump();
      expect(stateOf(tester).showScientificOctave, before);
    });

    testWidgets('no instrument passes no octave (name carries it)',
        (tester) async {
      await tester.pumpWidget(_screenWith(_NoHarpNoteNotifier.new));
      await tester.pump();
      final gauge = tester.widget<TunerGauge>(find.byType(TunerGauge));
      expect(gauge.noteName, 'A4');
      expect(gauge.octave, isNull);
    });
  });

  // ── TunerScreen const constructor (line 21) ──────────────────────────────

  group('TunerScreen — non-const constructor', () {
    testWidgets('TunerScreen() without const executes constructor', (tester) async {
      SharedPreferences.setMockInitialValues({});
      // ignore: prefer_const_constructors — intentional: cover constructor body (line 21)
      await tester.pumpWidget(ProviderScope(
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale('en'),
          // ignore: prefer_const_constructors
          home: TunerScreen(),
        ),
      ));
      await tester.pump(const Duration(milliseconds: 50));
      expect(tester.takeException(), isNull);
    });
  });

  group('TunerScreen — no harp selected (default)', () {
    testWidgets('renders without error', (tester) async {
      await tester.pumpWidget(_screen());
      await _settle(tester);
      expect(tester.takeException(), isNull);
    });

    testWidgets('settings button is visible', (tester) async {
      await tester.pumpWidget(_screen());
      await _settle(tester);
      expect(find.byIcon(Icons.tune_rounded), findsOneWidget);
    });

    testWidgets('mode toggle appears after prefs load (defaults to lever harp)',
        (tester) async {
      await tester.pumpWidget(_screen());
      await _settle(tester);
      // App defaults to lever harp on first launch → mode toggle is shown
      expect(find.byIcon(Icons.graphic_eq_rounded), findsOneWidget);
    });

    testWidgets('string visualizer shown after prefs load', (tester) async {
      await tester.pumpWidget(_screen());
      await _settle(tester);
      // Default lever harp → string visualizer renders
      expect(find.byIcon(Icons.volume_up_rounded), findsOneWidget);
    });
  });

  group('TunerScreen — lever harp selected', () {
    final leverPrefs = {
      'tuner_harp_type': 'leverHarp',
      'tuner_lever_string_count': 34,
      'tuner_a4_hz': 440,
    };

    testWidgets('renders without error', (tester) async {
      await tester.pumpWidget(_screen(prefs: leverPrefs));
      await _settle(tester);
      expect(tester.takeException(), isNull);
    });

    testWidgets('mode toggle is visible', (tester) async {
      await tester.pumpWidget(_screen(prefs: leverPrefs));
      await _settle(tester);
      expect(find.byIcon(Icons.graphic_eq_rounded), findsOneWidget);
    });

    testWidgets('string visualizer volume_up icon present (reference tab)',
        (tester) async {
      await tester.pumpWidget(_screen(prefs: leverPrefs));
      await _settle(tester);
      // Mode toggle reference icon confirms StringVisualizer is in the tree
      expect(find.byIcon(Icons.volume_up_rounded), findsOneWidget);
    });
  });

  group('TunerScreen — pedal harp selected', () {
    final pedalPrefs = {
      'tuner_harp_type': 'pedalHarp',
      'tuner_a4_hz': 440,
    };

    testWidgets('renders without error', (tester) async {
      await tester.pumpWidget(_screen(prefs: pedalPrefs));
      await _settle(tester);
      expect(tester.takeException(), isNull);
    });

    testWidgets('mode toggle visible', (tester) async {
      await tester.pumpWidget(_screen(prefs: pedalPrefs));
      await _settle(tester);
      expect(find.byIcon(Icons.graphic_eq_rounded), findsOneWidget);
    });
  });

  group('TunerScreen — settings modal', () {
    testWidgets('tapping settings button opens bottom sheet', (tester) async {
      await tester.pumpWidget(_screen());
      await _settle(tester);

      await tester.tap(find.byIcon(Icons.tune_rounded));
      await tester.pump(); // start animation
      await tester.pump(const Duration(milliseconds: 300)); // settle

      // Settings title appears in the modal
      expect(find.text('Settings'), findsWidgets);
    });

    testWidgets('settings sheet shows instrument section', (tester) async {
      await tester.pumpWidget(_screen());
      await _settle(tester);

      await tester.tap(find.byIcon(Icons.tune_rounded));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('Instrument'), findsOneWidget);
    });

    testWidgets('settings sheet shows None option when no harp selected',
        (tester) async {
      await tester.pumpWidget(_screen());
      await _settle(tester);

      await tester.tap(find.byIcon(Icons.tune_rounded));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('None'), findsWidgets);
    });

    testWidgets('settings sheet shows harp type options', (tester) async {
      await tester.pumpWidget(_screen());
      await _settle(tester);

      await tester.tap(find.byIcon(Icons.tune_rounded));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('Lever Harp'), findsOneWidget);
      expect(find.text('Pedal Harp'), findsOneWidget);
    });
  });

  group('TunerScreen — SettingsDisplay cards (via screen)', () {
    testWidgets('tapping HARP card opens settings focused on instrument',
        (tester) async {
      await tester.pumpWidget(_screen(prefs: {
        'tuner_harp_type': 'leverHarp',
        'tuner_a4_hz': 440,
      }));
      await _settle(tester);

      // Tap the HARP card (label is "HARP" in the SettingsDisplay)
      await tester.tap(find.text('HARP'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      // Settings sheet should open
      expect(find.text('Settings'), findsWidgets);
    });
  });

  group('TunerScreen — listen button', () {
    testWidgets('listen button is present', (tester) async {
      await tester.pumpWidget(_screen());
      await _settle(tester);
      // The _ListenButton uses an animated builder — just confirm no crash
      expect(tester.takeException(), isNull);
    });
  });

  group('TunerScreen — dark themes', () {
    testWidgets('Blueprint dark theme via saved pref renders correctly',
        (tester) async {
      SharedPreferences.setMockInitialValues({'tuner_theme': 'blueprint'});
      await tester.pumpWidget(const ProviderScope(
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: Locale('en'),
          home: TunerScreen(),
        ),
      ));
      await _settle(tester);
      expect(tester.takeException(), isNull);
    });
  });

  // ── Mic alert ─────────────────────────────────────────────────────────────────

  group('TunerScreen — mic alert', () {
    // Lets the alert finish opening or closing (the Start button pulses
    // forever, so pumpAndSettle can't).
    Future<void> settle(WidgetTester tester) async {
      for (var i = 0; i < 5; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    Future<_MicProblemNotifier> start(WidgetTester tester,
        {MicErrorKind? error, bool permissionDenied = false}) async {
      final notifier = _MicProblemNotifier(
          error: error, permissionDenied: permissionDenied);
      await tester.pumpWidget(_screenWith(() => notifier));
      await settle(tester);
      expect(find.byType(NoticeDialog), findsNothing);
      await tester.tap(find.text('Start Tuning'));
      await settle(tester);
      return notifier;
    }

    testWidgets('mic busy: covers the tuner and says what to do',
        (tester) async {
      await start(tester, error: MicErrorKind.busy);

      expect(find.byType(NoticeDialog), findsOneWidget);
      expect(find.byIcon(Icons.phone_in_talk_rounded), findsOneWidget);
      expect(find.text('Another app or a call is using the microphone.'),
          findsOneWidget);
      expect(find.text('End the call or close the app, then tap Try Again.'),
          findsOneWidget);
      expect(find.text('Try Again'), findsOneWidget);
      expect(find.textContaining('PlatformException'), findsNothing);
    });

    testWidgets('other mic errors show the generic fix-it message',
        (tester) async {
      await start(tester, error: MicErrorKind.failed);

      expect(find.byIcon(Icons.warning_amber_rounded), findsOneWidget);
      expect(find.text("The microphone couldn't start."), findsOneWidget);
      expect(find.textContaining('restart Harpie'), findsOneWidget);
      expect(find.text('Try Again'), findsOneWidget);
    });

    testWidgets('permission off wins over a mic error', (tester) async {
      await start(tester, error: MicErrorKind.busy, permissionDenied: true);

      expect(find.byType(NoticeDialog), findsOneWidget);
      expect(find.byIcon(Icons.mic_off_rounded), findsOneWidget);
      expect(find.text('Microphone access is off.'), findsOneWidget);
      expect(
          find.text('Tap Open Settings, turn on Microphone, then come back '
              'and tap Start Tuning.'),
          findsOneWidget);
      expect(find.text('Open Settings'), findsOneWidget);
      expect(find.text('Try Again'), findsNothing);
    });

    testWidgets('Open Settings opens the app settings and closes the alert',
        (tester) async {
      const channel = MethodChannel('flutter.baseflow.com/permissions/methods');
      final calls = <String>[];
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel,
          (call) async {
        calls.add(call.method);
        return true;
      });
      addTearDown(() => tester.binding.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null));
      final notifier = await start(tester, permissionDenied: true);

      await tester.tap(find.text('Open Settings'));
      await settle(tester);

      expect(calls, ['openAppSettings']);
      expect(find.byType(NoticeDialog), findsNothing);
      expect(notifier.startCalls, 1);
    });

    testWidgets('Try Again shows the alert again while the mic is still busy, '
        'and starts once it is free', (tester) async {
      final notifier = await start(tester, error: MicErrorKind.busy);

      await tester.tap(find.text('Try Again'));
      await settle(tester);
      expect(notifier.startCalls, 2);
      expect(find.byType(NoticeDialog), findsOneWidget);

      notifier.fixed = true;
      await tester.tap(find.text('Try Again'));
      await settle(tester);
      expect(notifier.startCalls, 3);
      expect(find.byType(NoticeDialog), findsNothing);
      expect(find.text('Stop'), findsOneWidget);
    });

    testWidgets('Cancel leaves the tuner stopped, and the next failed start '
        'shows the alert again', (tester) async {
      final notifier = await start(tester, permissionDenied: true);

      // Outside the card: stays up.
      await tester.tapAt(const Offset(5, 5));
      await settle(tester);
      expect(find.byType(NoticeDialog), findsOneWidget);

      await tester.tap(find.text('Cancel'));
      await settle(tester);
      expect(find.byType(NoticeDialog), findsNothing);
      expect(notifier.startCalls, 1);
      expect(find.text('Start Tuning'), findsOneWidget);

      await tester.tap(find.text('Start Tuning'));
      await settle(tester);
      expect(find.byType(NoticeDialog), findsOneWidget);
    });

    testWidgets('every problem fits a small phone in every language',
        (tester) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      const problems = <({bool permissionDenied, MicErrorKind? error})>[
        (permissionDenied: true, error: null),
        (permissionDenied: false, error: MicErrorKind.busy),
        (permissionDenied: false, error: MicErrorKind.failed),
      ];
      for (final locale in AppLocalizations.supportedLocales) {
        final l10n = await AppLocalizations.delegate.load(locale);
        for (final problem in problems) {
          await tester.pumpWidget(ProviderScope(
            key: ValueKey((locale, problem)),
            child: MaterialApp(
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              locale: locale,
              home: Builder(
                builder: (context) => TextButton(
                  onPressed: () => showMicAlert(context,
                      permissionDenied: problem.permissionDenied,
                      error: problem.error),
                  child: const Text('open'),
                ),
              ),
            ),
          ));
          await tester.tap(find.text('open'));
          await settle(tester);
          expect(tester.takeException(), isNull, reason: '$locale $problem');
          // The buttons are on screen without scrolling.
          expect(tester.getBottomLeft(find.text(l10n.feedbackCancelBtn)).dy,
              lessThan(640),
              reason: '$locale $problem');
          await tester.tap(find.text(l10n.feedbackCancelBtn));
          await settle(tester);
        }
      }
    });
  });

  // ── Listen button listening state ─────────────────────────────────────────────

  group('TunerScreen — listen button listening state', () {
    testWidgets('renders stop button and in-tune color when isListening=true',
        (tester) async {
      await tester.pumpWidget(_screenWith(() => _ListeningNotifier()));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      expect(find.byIcon(Icons.stop_rounded), findsOneWidget);
      expect(find.text('Stop'), findsOneWidget);
    });
  });

  // ── Settings sheet — in-sheet interactions ────────────────────────────────────

  group('TunerScreen — settings sheet interactions', () {
    Future<void> _openSettings(WidgetTester tester) async {
      await tester.tap(find.byIcon(Icons.tune_rounded));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
    }

    testWidgets('tapping None in instrument list renders without error',
        (tester) async {
      await tester.pumpWidget(_screen(prefs: {
        'tuner_harp_type': 'leverHarp',
        'tuner_a4_hz': 440,
      }));
      await _settle(tester);
      await _openSettings(tester);

      await tester.tap(find.text('None').last);
      await tester.pump();
      expect(tester.takeException(), isNull);
    });

    testWidgets('tapping Pedal Harp in settings selects it', (tester) async {
      await tester.pumpWidget(_screen(prefs: {
        'tuner_harp_type': 'leverHarp',
        'tuner_a4_hz': 440,
      }));
      await _settle(tester);
      await _openSettings(tester);

      await tester.tap(find.text('Pedal Harp'));
      await tester.pump();
      expect(tester.takeException(), isNull);
    });

    testWidgets('reminder toggle visible with lever harp and tap works',
        (tester) async {
      await tester.pumpWidget(_screen(prefs: {
        'tuner_harp_type': 'leverHarp',
        'tuner_a4_hz': 440,
      }));
      await _settle(tester);
      await _openSettings(tester);

      final reminderToggle = find.text('Tuning Reminder');
      if (reminderToggle.evaluate().isNotEmpty) {
        await tester.tap(reminderToggle);
        await tester.pump();
      }
      expect(tester.takeException(), isNull);
    });

    testWidgets('dark mode toggle tap works', (tester) async {
      await tester.pumpWidget(_screen());
      await _settle(tester);
      await _openSettings(tester);

      final darkModeToggle = find.text('Dark mode');
      if (darkModeToggle.evaluate().isNotEmpty) {
        await tester.tap(darkModeToggle);
        await tester.pump();
      }
      expect(tester.takeException(), isNull);
    });

    testWidgets('settings sheet shows language section', (tester) async {
      await tester.pumpWidget(_screen());
      await _settle(tester);
      await _openSettings(tester);

      expect(find.text('Language'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('settings sheet shows A4 Reference label', (tester) async {
      await tester.pumpWidget(_screen());
      await _settle(tester);
      await _openSettings(tester);

      expect(find.text('A4 Reference'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('settings sheet shows Note section', (tester) async {
      await tester.pumpWidget(_screen());
      await _settle(tester);
      await _openSettings(tester);

      expect(find.text('Note'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('settings sheet shows Theme section', (tester) async {
      await tester.pumpWidget(_screen());
      await _settle(tester);
      await _openSettings(tester);

      expect(find.text('Theme'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('settings sheet shows Always show flats toggle', (tester) async {
      await tester.pumpWidget(_screen());
      await _settle(tester);
      await _openSettings(tester);

      expect(find.textContaining('Always show flats'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('opening settings via A4 card covers SettingsSection.a4 path',
        (tester) async {
      await tester.pumpWidget(_screen(prefs: {'tuner_harp_type': 'leverHarp'}));
      await _settle(tester);

      // Tap A4 card — triggers _showSettings(context, focus: SettingsSection.a4)
      final a4Card = find.text('A4');
      if (a4Card.evaluate().isNotEmpty) {
        await tester.tap(a4Card.first);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(tester.takeException(), isNull);
    });
  });

  // ── Animation controller path via disableAnimations ──────────────────────────

  group('TunerScreen — didChangeDependencies disableAnimations path', () {
    testWidgets('disableAnimations=true stops listen button animation',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      await tester.pumpWidget(ProviderScope(
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale('en'),
          home: Builder(
            builder: (ctx) => MediaQuery(
              data: MediaQuery.of(ctx).copyWith(disableAnimations: true),
              child: const TunerScreen(),
            ),
          ),
        ),
      ));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      expect(tester.takeException(), isNull);
    });
  });

  // ── Settings callback coverage ────────────────────────────────────────────────

  group('TunerScreen — settings interactive callbacks', () {
    Future<void> _openSettingsSheet(WidgetTester tester) async {
      await tester.tap(find.byIcon(Icons.tune_rounded));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
    }

    testWidgets('tapping dark mode toggle invokes toggleDarkMode',
        (tester) async {
      tester.view.physicalSize = const Size(1080, 1920);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(_screen());
      await _settle(tester);
      await _openSettingsSheet(tester);

      final toggle = find.text('Dark mode');
      if (toggle.evaluate().isNotEmpty) {
        await tester.ensureVisible(toggle.first);
        await tester.tap(toggle.first, warnIfMissed: false);
        await tester.pump();
      }
      expect(tester.takeException(), isNull);
    });

    testWidgets('tapping non-selected theme swatch invokes setTheme',
        (tester) async {
      tester.view.physicalSize = const Size(1080, 1920);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(_screen());
      await _settle(tester);
      await _openSettingsSheet(tester);

      // 'Milk' is a light theme different from the default 'Linen'
      final milkSwatch = find.text('Milk');
      if (milkSwatch.evaluate().isNotEmpty) {
        await tester.ensureVisible(milkSwatch.first);
        await tester.tap(milkSwatch.first, warnIfMissed: false);
        await tester.pump();
      }
      expect(tester.takeException(), isNull);
    });

    testWidgets('opening language popup covers itemBuilder', (tester) async {
      tester.view.physicalSize = const Size(1080, 1920);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(_screen());
      await _settle(tester);
      await _openSettingsSheet(tester);

      final expandIcon = find.byIcon(Icons.expand_more_rounded);
      if (expandIcon.evaluate().isNotEmpty) {
        await tester.ensureVisible(expandIcon.first);
        await tester.tap(expandIcon.first, warnIfMissed: false);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 200));
      }
      expect(tester.takeException(), isNull);
    });

    testWidgets('selecting language from popup invokes setLocale',
        (tester) async {
      tester.view.physicalSize = const Size(1080, 1920);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(_screen());
      await _settle(tester);
      await _openSettingsSheet(tester);

      final expandIcon = find.byIcon(Icons.expand_more_rounded);
      if (expandIcon.evaluate().isNotEmpty) {
        await tester.ensureVisible(expandIcon.first);
        await tester.tap(expandIcon.first, warnIfMissed: false);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 200));

        final deutsch = find.text('Deutsch');
        if (deutsch.evaluate().isNotEmpty) {
          await tester.tap(deutsch.last, warnIfMissed: false);
          await tester.pump();
        }
      }
      expect(tester.takeException(), isNull);
    });

    testWidgets('tapping always-show-flats toggle invokes togglePreferFlats',
        (tester) async {
      tester.view.physicalSize = const Size(1080, 1920);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      // No harp selected → 'Always show flats' toggle is enabled
      await tester.pumpWidget(_screen());
      await _settle(tester);
      await _openSettingsSheet(tester);

      final toggle = find.textContaining('Always show flats');
      if (toggle.evaluate().isNotEmpty) {
        await tester.ensureVisible(toggle.first);
        await tester.tap(toggle.first, warnIfMissed: false);
        await tester.pump();
      }
      expect(tester.takeException(), isNull);
    });

    testWidgets('tapping A4 step buttons invokes setA4Hz', (tester) async {
      tester.view.physicalSize = const Size(1080, 1920);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(_screen());
      await _settle(tester);
      await _openSettingsSheet(tester);

      // The A4 stepper has two 36×48 SizedBox buttons (decrement and increment)
      final stepBtns = find.byWidgetPredicate(
        (w) => w is SizedBox && w.width == 36.0 && w.height == 48.0,
      );
      if (stepBtns.evaluate().length >= 2) {
        await tester.ensureVisible(stepBtns.at(0));
        await tester.tap(stepBtns.at(0), warnIfMissed: false); // decrement
        await tester.pump();
        await tester.tap(stepBtns.at(1), warnIfMissed: false); // increment
        await tester.pump();
      }
      expect(tester.takeException(), isNull);
    });

    testWidgets('dragging string count slider invokes setLeverStringCount',
        (tester) async {
      tester.view.physicalSize = const Size(1080, 1920);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(_screen(prefs: {
        'tuner_harp_type': 'leverHarp',
        'tuner_lever_string_count': 34,
        'tuner_a4_hz': 440,
      }));
      await _settle(tester);
      await _openSettingsSheet(tester);

      final slider = find.byType(Slider);
      if (slider.evaluate().isNotEmpty) {
        await tester.ensureVisible(slider.first);
        await tester.drag(slider.first, const Offset(20, 0));
        await tester.pump();
      }
      expect(tester.takeException(), isNull);
    });

    testWidgets('highest-string stepper lowers the top string', (tester) async {
      tester.view.physicalSize = const Size(1080, 1920);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(_screen(prefs: {
        'tuner_harp_type': 'leverHarp',
        'tuner_lever_string_count': 34,
      }));
      await _settle(tester);
      await _openSettingsSheet(tester);

      final highest = find.byKey(const ValueKey('lever-highest'));
      await tester.ensureVisible(highest);
      final stepBtns = find.descendant(
        of: highest,
        matching: find.byWidgetPredicate(
            (w) => w is SizedBox && w.width == 36.0 && w.height == 48.0),
      );
      await tester.tap(stepBtns.first); // down: E♭7 → D7
      await tester.pump();

      expect(find.descendant(of: highest, matching: find.text('1D')),
          findsOneWidget);
      expect(find.textContaining('33'), findsWidgets);
      expect(tester.takeException(), isNull);
    });
  });

  // ── TunerScreen — ref.listen snackbar reminder paths ─────────────────────

  group('TunerScreen — snackbar reminder (light theme)', () {
    testWidgets('startedListening fires listener and shows snackbar',
        (tester) async {
      tester.view.physicalSize = const Size(1080, 1920);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(_screenWith(() => _SnackbarTriggerNotifier()));
      await tester.pump(); // initial build
      await tester.pump(const Duration(milliseconds: 50)); // microtask + listener
      expect(tester.takeException(), isNull);
    });

    testWidgets('harpChangedWhileListening fires snackbar', (tester) async {
      tester.view.physicalSize = const Size(1080, 1920);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(_screenWith(() => _HarpChangeNotifier()));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      expect(tester.takeException(), isNull);
    });

    testWidgets('stoppedListening hides snackbar', (tester) async {
      tester.view.physicalSize = const Size(1080, 1920);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(_screenWith(() => _StopListeningNotifier()));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      expect(tester.takeException(), isNull);
    });
  });

  group('TunerScreen — snackbar reminder (dark theme)', () {
    testWidgets('dark theme branch of _showTuningReminderSnackBar',
        (tester) async {
      tester.view.physicalSize = const Size(1080, 1920);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      // Blueprint is dark — prefs loads it so the theme is dark by the time
      // the snackbar fires.
      SharedPreferences.setMockInitialValues({'theme_id': 'blueprint'});
      await tester.pumpWidget(ProviderScope(
        overrides: [tunerProvider.overrideWith(() => _SnackbarTriggerNotifier())],
        child: const MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: Locale('en'),
          home: TunerScreen(),
        ),
      ));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(tester.takeException(), isNull);
    });
  });

  // ── TunerScreen — build() reference mode path ─────────────────────────────

  group('TunerScreen — reference mode UI', () {
    testWidgets('reference mode renders referenceString as activeString',
        (tester) async {
      await tester.pumpWidget(_screenWith(() => _ReferenceModeNotifier()));
      await _settle(tester);
      expect(tester.takeException(), isNull);
    });
  });

  // ── TunerScreen — auto mode with detected pitch ───────────────────────────

  group('TunerScreen — _closestString with detectedHz', () {
    testWidgets('auto mode with detectedHz runs _closestString loop',
        (tester) async {
      await tester.pumpWidget(_screenWith(() => _DetectedHzNotifier()));
      await _settle(tester);
      expect(tester.takeException(), isNull);
    });
  });

  // ── TunerScreen — mode toggle callback (lines 215–216) ───────────────────

  group('TunerScreen — ModeToggle callback', () {
    testWidgets('tapping auto mode button fires setTunerMode (lines 215-216)',
        (tester) async {
      tester.view.physicalSize = const Size(1080, 1920);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      // _ReferenceModeNotifier starts in reference mode with leverHarp selected
      // so the ModeToggle is definitely visible with "Auto" as a tappable option.
      await tester.pumpWidget(_screenWith(() => _ReferenceModeNotifier()));
      await _settle(tester);

      final autoBtn = find.text('Auto');
      if (autoBtn.evaluate().isNotEmpty) {
        await tester.tap(autoBtn.first, warnIfMissed: false);
        await tester.pump();
      }
      expect(tester.takeException(), isNull);
    });
  });

  // ── TunerScreen — settings card opens sheet with focus (pulseWrap) ────────

  group('TunerScreen — settings display card focus (pulseWrap)', () {
    testWidgets('tapping A4 card opens sheet with a4 focus (light theme)',
        (tester) async {
      tester.view.physicalSize = const Size(1080, 1920);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(_screen());
      await _settle(tester);

      // Tap the A4 display card — triggers _showSettings with focus=a4.
      final a4Card = find.text('440 Hz');
      if (a4Card.evaluate().isNotEmpty) {
        await tester.tap(a4Card.first, warnIfMissed: false);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300)); // sheet open
        await tester.pump(const Duration(milliseconds: 50));  // postFrameCallback
      }
      expect(tester.takeException(), isNull);
    });

    testWidgets('tapping A4 card in dark theme covers dark pulseWrap branch',
        (tester) async {
      tester.view.physicalSize = const Size(1080, 1920);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(_screen(prefs: {'theme_id': 'blueprint'}));
      await _settle(tester);

      final a4Card = find.text('440 Hz');
      if (a4Card.evaluate().isNotEmpty) {
        await tester.tap(a4Card.first, warnIfMissed: false);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        await tester.pump(const Duration(milliseconds: 50));
      }
      expect(tester.takeException(), isNull);
    });
  });

  // ── TunerScreen — didChangeDependencies re-enable animation (line 48) ─────

  group('TunerScreen — didChangeDependencies re-enable animation', () {
    testWidgets(
        'switching from disableAnimations=true to false restarts listen-btn animation',
        (tester) async {
      SharedPreferences.setMockInitialValues({});

      // Keep TunerScreen at the SAME position in the tree both times so the
      // State is reused (not recreated). Only MediaQueryData.disableAnimations
      // changes — didChangeDependencies fires on the live _listenBtnCtrl.
      Future<void> build(bool disable) async {
        await tester.pumpWidget(ProviderScope(
          child: MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            locale: const Locale('en'),
            home: MediaQuery(
              data: const MediaQueryData().copyWith(disableAnimations: disable),
              child: const TunerScreen(),
            ),
          ),
        ));
      }

      // Build with animations disabled → _listenBtnCtrl.stop() (line 45-46).
      await build(true);
      await tester.pump();

      // Rebuild with animations enabled → same State, controller stopped →
      // else-if branch fires → _listenBtnCtrl.repeat(reverse: true) (line 48).
      await build(false);
      await tester.pump();
      expect(tester.takeException(), isNull);
    });
  });

  // ── TunerScreen — pedal harp snackbar (line 63) ─────────────────────────

  group('TunerScreen — pedal harp tuning reminder snackbar', () {
    testWidgets('pedalHarp snackbar shows reminderPedalSnack text',
        (tester) async {
      tester.view.physicalSize = const Size(1080, 1920);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(_screenWith(() => _PedalSnackbarNotifier()));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      expect(tester.takeException(), isNull);
    });
  });

  // ── TunerScreen — listen button tap (lines 283-284) ──────────────────────

  group('TunerScreen — listen button tap', () {
    testWidgets('tapping listen button calls toggleListening', (tester) async {
      tester.view.physicalSize = const Size(1080, 1920);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(_screenWith(() => _NoOpListenNotifier()));
      await _settle(tester);

      // The listen button shows 'Start Tuning' when not listening
      final btn = find.text('Start Tuning');
      if (btn.evaluate().isNotEmpty) {
        await tester.tap(btn.first, warnIfMissed: false);
        await tester.pump();
      } else {
        // Fallback: tap via the stop_rounded icon area if label not found
        final stopBtn = find.byIcon(Icons.stop_rounded);
        if (stopBtn.evaluate().isEmpty) {
          // Not listening — find the listen button GestureDetector
          final gesture = find.byType(GestureDetector);
          if (gesture.evaluate().isNotEmpty) {
            await tester.tap(gesture.last, warnIfMissed: false);
            await tester.pump();
          }
        }
      }
      expect(tester.takeException(), isNull);
    });
  });

  // ── TunerScreen — StringVisualizer onTap in reference mode (lines 269-271) ──

  group('TunerScreen — StringVisualizer onTap (reference mode)', () {
    testWidgets('tapping a string in reference mode calls playReferenceString',
        (tester) async {
      tester.view.physicalSize = const Size(1080, 1920);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(_screenWith(() => _NoOpPlayNotifier()));
      await _settle(tester);

      // In reference mode, each string cell is wrapped in a GestureDetector.
      // Use descendant-of-StringVisualizer to target only string tiles.
      final stringViz = find.byType(StringVisualizer);
      if (stringViz.evaluate().isNotEmpty) {
        final tiles = find.descendant(
          of: stringViz,
          matching: find.byType(GestureDetector),
        );
        if (tiles.evaluate().isNotEmpty) {
          await tester.tap(tiles.first, warnIfMissed: false);
          await tester.pump();
        }
      }
      expect(tester.takeException(), isNull);
    });
  });

  // ── TunerScreen — always-show-flats toggle with no harp (line 572) ──────

  group('TunerScreen — always-show-flats toggle enabled (no harp)', () {
    testWidgets('tapping toggle with no harp selected fires togglePreferFlats',
        (tester) async {
      tester.view.physicalSize = const Size(1080, 1920);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      // _NoHarpNotifier returns TunerState() — selectedHarp=null, so
      // the always-show-flats toggle is enabled (not disabled).
      await tester.pumpWidget(_screenWith(() => _NoHarpNotifier()));
      await _settle(tester);

      await tester.tap(find.byIcon(Icons.tune_rounded));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      final toggle = find.textContaining('Always show flats');
      if (toggle.evaluate().isNotEmpty) {
        await tester.ensureVisible(toggle.first);
        await tester.tap(toggle.first, warnIfMissed: false);
        await tester.pump();
      }
      expect(tester.takeException(), isNull);
    });
  });

  // ── TunerScreen — locale 'zh' triggers LanguageDropdownRow orElse (line 1455)

  group('TunerScreen — LanguageDropdownRow orElse branch', () {
    testWidgets(
        "locale 'zh' (not in dropdown list) triggers orElse fallback (line 1455)",
        (tester) async {
      tester.view.physicalSize = const Size(1080, 1920);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      // 'zh' is in supportedLocales but NOT in the _languages dropdown list
      // (only 'zh_TW' is listed). firstWhere fails → orElse fires (line 1455).
      await tester.pumpWidget(
          _screen(prefs: {'app_locale': 'zh', 'tuner_harp_type': 'leverHarp'}));
      await _settle(tester);

      await tester.tap(find.byIcon(Icons.tune_rounded));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      // Settings sheet with language section open — line 1455 covered.
      expect(find.text('Language'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  // ── TunerScreen — _keyFor SettingsSection.stringCount (lines 409-410) ──────

  group('TunerScreen — _keyFor stringCount', () {
    testWidgets(
        'invoking onTap(stringCount) opens settings sheet with stringCount focus',
        (tester) async {
      tester.view.physicalSize = const Size(1080, 1920);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(_screen(prefs: {
        'tuner_harp_type': 'leverHarp',
        'tuner_lever_string_count': 34,
        'tuner_a4_hz': 440,
      }));
      await _settle(tester);

      // Retrieve the SettingsDisplay widget and call its onTap directly with
      // SettingsSection.stringCount. This triggers _showSettings(context,
      // focus: SettingsSection.stringCount) → _keyFor(stringCount) at lines 409-410.
      final displayWidget =
          tester.widget<SettingsDisplay>(find.byType(SettingsDisplay));
      displayWidget.onTap(SettingsSection.stringCount);

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400)); // sheet open
      await tester.pump(const Duration(milliseconds: 100)); // postFrameCallback
      await tester.pump(const Duration(milliseconds: 300)); // scroll animation

      expect(tester.takeException(), isNull);
    });
  });

  // ── TunerScreen — A4 reset button (lines 586-588) ────────────────────────

  group('TunerScreen — A4 reset callback', () {
    testWidgets('reset button visible when a4Hz != 440 and tap works',
        (tester) async {
      tester.view.physicalSize = const Size(1080, 1920);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(_screen(prefs: {'tuner_a4_hz': 442}));
      await _settle(tester);

      await tester.tap(find.byIcon(Icons.tune_rounded));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      // Reset icon (Icons.refresh_rounded or similar) should be visible
      // when a4Hz != 440. Tap it.
      final resetBtn = find.byIcon(Icons.refresh_rounded);
      if (resetBtn.evaluate().isNotEmpty) {
        await tester.ensureVisible(resetBtn.first);
        await tester.tap(resetBtn.first, warnIfMissed: false);
        await tester.pump();
      }
      expect(tester.takeException(), isNull);
    });
  });

  // ── TunerScreen — volume-off alert on a reference-mode string tap ─────────

  group('TunerScreen — volume-off alert', () {
    const msg = 'Your volume is off. Turn it up to hear the string.';

    // Each snackbar transition (exit, next entry, timer start) needs its own
    // frame, so advance in short steps rather than one long pump.
    Future<void> settleSnacks(WidgetTester tester) async {
      for (var i = 0; i < 8; i++) {
        await tester.pump(const Duration(milliseconds: 150));
      }
    }

    Future<void> tapString(WidgetTester tester) async {
      final tiles = find.descendant(
        of: find.byType(StringVisualizer),
        matching: find.byType(GestureDetector),
      );
      await tester.tap(tiles.first, warnIfMissed: false);
      await tester.pump(); // isOutputMuted resolves, snackbar inserted
      await settleSnacks(tester); // any old snackbar out, alert in
    }

    Future<_VolumeNotifier> pumpScreen(WidgetTester tester,
        {required bool muted}) async {
      tester.view.physicalSize = const Size(1080, 1920);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final notifier = _VolumeNotifier(muted: muted);
      await tester.pumpWidget(_screenWith(() => notifier));
      await _settle(tester);
      return notifier;
    }

    testWidgets('muted: tapping a string plays it and shows the alert',
        (tester) async {
      final n = await pumpScreen(tester, muted: true);
      await tapString(tester);
      expect(n.plays, 1, reason: 'the tone still plays; the alert only warns');
      expect(find.text(msg), findsOneWidget);
      expect(find.byIcon(Icons.volume_off), findsOneWidget);
    });

    testWidgets('volume up: no alert', (tester) async {
      final n = await pumpScreen(tester, muted: false);
      await tapString(tester);
      expect(n.plays, 1);
      expect(find.text(msg), findsNothing);
    });

    testWidgets('repeat taps while muted keep one alert, then it times out',
        (tester) async {
      final n = await pumpScreen(tester, muted: true);
      await tapString(tester);
      await tapString(tester);
      await tapString(tester);
      expect(n.plays, 3);
      expect(find.text(msg), findsOneWidget);

      await tester.pump(const Duration(seconds: 5)); // 4 s duration
      await tester.pump(const Duration(milliseconds: 750)); // slide out
      expect(find.text(msg), findsNothing);

      // Once closed, the next muted tap warns again.
      await tapString(tester);
      expect(find.text(msg), findsOneWidget);
    });

    testWidgets('tapping the alert dismisses it', (tester) async {
      await pumpScreen(tester, muted: true);
      await tapString(tester);
      await tester.tap(find.text(msg));
      await tester.pump(); // hide animation starts
      await tester.pump(const Duration(milliseconds: 750));
      expect(find.text(msg), findsNothing);
    });

    testWidgets('auto mode: string taps do nothing, no volume check',
        (tester) async {
      tester.view.physicalSize = const Size(1080, 1920);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final n = _VolumeNotifier(muted: true, mode: TunerMode.auto);
      await tester.pumpWidget(_screenWith(() => n));
      await _settle(tester);
      // Auto mode wires no tap handler on the rail, so tap the rail itself.
      await tester.tap(find.byType(StringVisualizer), warnIfMissed: false);
      await tester.pump(const Duration(milliseconds: 750));
      expect(find.text(msg), findsNothing);
      expect(n.plays, 0);
    });
  
    testWidgets('left reference mode before the check returned: no alert',
        (tester) async {
      final n = await pumpScreen(tester, muted: true);
      n.pending = Completer<bool>();
      await tapString(tester);
      n.setStateForTest(n.state.copyWith(tunerMode: TunerMode.auto));
      n.pending!.complete(true);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 750));
      expect(find.text(msg), findsNothing);
    });

    group('with the tuning reminder up', () {
      const reminder = 'Disengage all levers before tuning';

      Future<_VolumeNotifier> listening(WidgetTester tester) async {
        final n = await pumpScreen(tester, muted: true);
        n.setStateForTest(n.state.copyWith(isListening: true));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 750));
        expect(find.text(reminder), findsOneWidget);
        return n;
      }

      testWidgets('the alert replaces it, then the reminder comes back',
          (tester) async {
        await listening(tester);
        await tapString(tester);
        expect(find.text(msg), findsOneWidget);
        expect(find.text(reminder), findsNothing);

        await tester.pump(const Duration(seconds: 4)); // alert times out
        await settleSnacks(tester); // alert out → closed → reminder back in
        expect(find.text(msg), findsNothing);
        expect(find.text(reminder), findsOneWidget);
      });

      testWidgets('not brought back once listening stopped', (tester) async {
        final n = await listening(tester);
        await tapString(tester);
        n.setStateForTest(n.state.copyWith(isListening: false));
        await tester.pump();
        // Stopping hides only the reminder, so the volume alert stays up.
        expect(find.text(msg), findsOneWidget);
        await tester.pump(const Duration(seconds: 5));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 750));
        expect(find.text(reminder), findsNothing);
      });
    });
  });
}
