// Listening that starts by itself when the app opens: who gets it, when it
// stays quiet, when it stops, and what the screen shows around it.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:harp_tuner/data/harp_presets.dart';
import 'package:harp_tuner/l10n/app_localizations.dart';
import 'package:harp_tuner/models/harp_type.dart';
import 'package:harp_tuner/providers/layout_provider.dart';
import 'package:harp_tuner/providers/tuner_provider.dart';
import 'package:harp_tuner/screens/tuner_screen.dart';
import 'package:harp_tuner/services/analytics_service.dart';
import 'package:harp_tuner/services/audio_output_service.dart';
import 'package:harp_tuner/services/feedback_service.dart';
import 'package:harp_tuner/services/pitch_detection_service.dart';
import 'package:harp_tuner/services/tone_player_service.dart';
import 'package:harp_tuner/services/tuning_analytics.dart';
import 'package:harp_tuner/theme/app_theme.dart';
import 'package:harp_tuner/widgets/device_tuner.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/fake_screen_wake.dart';

// ignore_for_file: invalid_use_of_visible_for_testing_member, library_private_types_in_public_api

class _Mic extends PitchDetectionService {
  bool granted = true;
  int asked = 0, starts = 0, stops = 0;
  StreamController<PitchResult?>? frames;
  Completer<bool>? holdCheck, holdRequest;

  bool get open => frames != null;

  @override
  void prewarm() {}
  @override
  Future<bool> requestPermission() async {
    asked++;
    return holdRequest == null ? granted : await holdRequest!.future;
  }

  @override
  Future<bool> checkPermission() async =>
      holdCheck == null ? granted : await holdCheck!.future;
  @override
  Stream<PitchResult?> start() {
    starts++;
    return (frames = StreamController<PitchResult?>.broadcast(sync: true))
        .stream;
  }

  @override
  void stop() {
    stops++;
    frames = null;
  }

  @override
  void dispose() {}
}

class _Output extends AudioOutputService {
  bool playing = false;
  @override
  Future<bool> isOtherAudioPlaying() async => playing;
  @override
  Future<bool> isMuted() async => false;
}

class _Tone extends TonePlayerService {
  @override
  Future<void> play(double hz) async {}
  @override
  Future<void> stop() async {}
  @override
  Future<void> fadeOutAndStop() async {}
  @override
  void precompute(List<double> frequencies) {}
  @override
  void dispose() {}
}

class _Notifier extends TunerNotifier {
  _Notifier(this.mic, this.output, this.wake);
  final _Mic mic;
  final _Output output;
  final FakeScreenWake wake;
  @override
  TunerState build() {
    injectServicesForTest(
        pitchDetection: mic,
        tonePlayer: _Tone(),
        audioOutput: output,
        screenWake: wake);
    return super.build();
  }
}

class _Sink implements AnalyticsSink {
  final events = <(String, Map<String, Object>)>[];
  @override
  Future<void> logEvent(String name, Map<String, Object> params) async =>
      events.add((name, params));
  @override
  Future<void> setUserProperty(String name, String? value) async {}
  @override
  Future<void> setCollectionEnabled(bool enabled) async {}
  Iterable<Map<String, Object>> named(String n) =>
      events.where((e) => e.$1 == n).map((e) => e.$2);
}

const _tuned = {'tuner_has_tuned': true};
const _known = {'tuner_has_tuned': true, 'tuner_listen_on_open_note_seen': true};
final _a4 = PitchResult(440);

late _Mic mic;
late _Output output;
late FakeScreenWake wake;
late DateTime now;

Widget _app(Map<String, Object> prefs, {Locale locale = const Locale('en')}) {
  SharedPreferences.setMockInitialValues(prefs);
  return ProviderScope(
    overrides: [
      tunerProvider.overrideWith(() => _Notifier(mic, output, wake)),
    ],
    child: MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      locale: locale,
      home: const TunerScreen(),
    ),
  );
}

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 8; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

TunerState _state(WidgetTester tester) => ProviderScope.containerOf(
        tester.element(find.byType(TunerScreen)))
    .read(tunerProvider);
TunerNotifier _notifier(WidgetTester tester) => ProviderScope.containerOf(
        tester.element(find.byType(TunerScreen)))
    .read(tunerProvider.notifier);

Future<void> _leave(WidgetTester tester) async {
  for (final s in [
    AppLifecycleState.inactive,
    AppLifecycleState.hidden,
    AppLifecycleState.paused,
  ]) {
    tester.binding.handleAppLifecycleStateChanged(s);
  }
  await tester.pump();
}

Future<void> _comeBack(WidgetTester tester) async {
  for (final s in [
    AppLifecycleState.hidden,
    AppLifecycleState.inactive,
    AppLifecycleState.resumed,
  ]) {
    tester.binding.handleAppLifecycleStateChanged(s);
  }
  await _settle(tester);
}

void main() {
  setUp(() {
    mic = _Mic();
    output = _Output();
    wake = FakeScreenWake();
    now = DateTime(2026, 12, 26, 9);
    TunerScreen.clock = () => now;
  });
  tearDown(() => TunerScreen.clock = DateTime.now);

  final l10n = lookupAppLocalizations(const Locale('en'));

  group('opening the app', () {
    testWidgets('listens for someone who has tuned before', (tester) async {
      await tester.pumpWidget(_app(_known));
      await _settle(tester);
      expect(_state(tester).isListening, isTrue);
      expect(_state(tester).autoStarted, isTrue);
      expect(mic.open, isTrue);
      expect(mic.asked, 0, reason: 'never brings up the permission question');
      _notifier(tester).stopListening();
    });

    testWidgets('an update from a version before this one counts too',
        (tester) async {
      await tester.pumpWidget(_app({'analytics_once_first_in_tune': true}));
      await _settle(tester);
      expect(_state(tester).isListening, isTrue);
      _notifier(tester).stopListening();
    });

    for (final (name, prefs, setUpMic) in <(String, Map<String, Object>, void Function())>[
      ('never tuned a string', {}, () {}),
      ('switched off', {..._known, 'tuner_listen_on_open': false}, () {}),
      ('no mic permission', _known, () => mic.granted = false),
      ('music is playing', _known, () => output.playing = true),
      ('a notice is due', {..._known, kInstrumentQuestionDueKey: true}, () {}),
    ]) {
      testWidgets('stays idle, without a word: $name', (tester) async {
        setUpMic();
        await tester.pumpWidget(_app(prefs));
        await _settle(tester);
        expect(_state(tester).isListening, isFalse);
        expect(mic.starts, 0);
        expect(mic.asked, 0);
        expect(find.byIcon(Icons.mic_off_rounded), findsNothing);
      });
    }

    testWidgets('waits until the app is in front', (tester) async {
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      await tester.pumpWidget(_app(_known));
      await _settle(tester);
      expect(mic.starts, 0);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await _settle(tester);
      expect(mic.starts, 1);
      _notifier(tester).stopListening();
    });

    testWidgets('Start then Stop during the checks wins', (tester) async {
      mic.holdCheck = Completer();
      await tester.pumpWidget(_app(_known));
      await _settle(tester);
      await _notifier(tester).startListening();
      _notifier(tester).stopListening();
      mic.holdCheck!.complete(true);
      await _settle(tester);
      expect(_state(tester).isListening, isFalse);
      expect(mic.starts, 1);
    });

    testWidgets('settings opened during the checks: stays idle',
        (tester) async {
      mic.holdCheck = Completer();
      await tester.pumpWidget(_app(_known));
      await _settle(tester);
      await tester.tap(find.text(l10n.settingsTitle));
      await _settle(tester);
      mic.holdCheck!.complete(true);
      await _settle(tester);
      expect(_state(tester).isListening, isFalse);
    });
  });

  group('the mic will not start', () {
    const busy = PitchServiceError(
        isPermissionError: false, message: 'x', kind: MicErrorKind.busy);

    testWidgets('by itself: back to idle, no alert; Start then shows it',
        (tester) async {
      await tester.pumpWidget(_app(_known));
      await _settle(tester);
      mic.frames!.addError(busy);
      await _settle(tester);
      expect(_state(tester).isListening, isFalse);
      expect(find.text(l10n.errorMicBusyTitle), findsNothing);

      await _notifier(tester).startListening();
      mic.frames!.addError(busy);
      await _settle(tester);
      expect(find.text(l10n.errorMicBusyTitle), findsOneWidget);
    });

    testWidgets('failing later, once it worked, shows the alert',
        (tester) async {
      await tester.pumpWidget(_app(_known));
      await _settle(tester);
      mic.frames!.add(null);
      mic.frames!.addError(busy);
      await _settle(tester);
      expect(find.text(l10n.errorMicBusyTitle), findsOneWidget);
    });
  });

  group('stopping', () {
    testWidgets('by itself after 2 minutes without a pitch', (tester) async {
      await tester.pumpWidget(_app(_known));
      await _settle(tester);
      await tester.pump(const Duration(seconds: 100));
      mic.frames!.add(_a4); // starts the 2 minutes again
      await tester.pump(const Duration(seconds: 100));
      mic.frames!.add(null); // silence doesn't
      expect(_state(tester).isListening, isTrue);
      await tester.pump(const Duration(seconds: 21));
      expect(_state(tester).isListening, isFalse);
      expect(mic.open, isFalse);
      expect(wake.disableCount, greaterThan(0));
      await _settle(tester);
    });

    testWidgets('never by itself after the Start key', (tester) async {
      await tester.pumpWidget(_app({}));
      await _settle(tester);
      await _notifier(tester).startListening();
      await tester.pump(const Duration(minutes: 5));
      expect(_state(tester).isListening, isTrue);
      _notifier(tester).stopListening();
    });

    testWidgets('no "having trouble?" note after an unheard automatic start',
        (tester) async {
      FeedbackService.instance.availableForTest = true;
      addTearDown(() => FeedbackService.instance.availableForTest = false);
      await tester.pumpWidget(_app(_known));
      await _settle(tester);
      now = now.add(const Duration(minutes: 3));
      await tester.pump(const Duration(minutes: 3));
      await _settle(tester);
      expect(_state(tester).isListening, isFalse);
      expect(find.text(l10n.feedbackTroubleTitle), findsNothing);
    });
  });

  group('leaving the app', () {
    testWidgets('lets go of the mic and takes it back', (tester) async {
      await tester.pumpWidget(_app({}));
      await _settle(tester);
      await _notifier(tester).startListening();
      await _leave(tester);
      expect(mic.open, isFalse);
      expect(wake.disableCount, 1);
      now = now.add(const Duration(minutes: 1));
      await _comeBack(tester);
      expect(mic.open, isTrue);
      expect(_state(tester).isListening, isTrue);
      expect(_state(tester).autoStarted, isFalse);
      _notifier(tester).stopListening();
    });

    testWidgets('left while Start asks for permission: the mic waits',
        (tester) async {
      await tester.pumpWidget(_app({}));
      await _settle(tester);
      mic.holdRequest = Completer();
      unawaited(_notifier(tester).startListening());
      await tester.pump();
      await _leave(tester);
      mic.holdRequest!.complete(true);
      await tester.pump();
      expect(mic.starts, 0);
      await _comeBack(tester);
      expect(_state(tester).isListening, isTrue);
      expect(mic.open, isTrue);
      _notifier(tester).stopListening();
      await _settle(tester);
    });

    // Android: the mic is off while a tapped string plays, and that tone is
    // "music" to the system.
    testWidgets('notification shade while a tapped string plays: goes on',
        (tester) async {
      await tester.pumpWidget(_app({}));
      await _settle(tester);
      await _notifier(tester).startListening();
      unawaited(_notifier(tester)
          .playReferenceString(HarpPresets.leverHarp(34).first));
      await tester.pump();
      expect(mic.open, isFalse);
      output.playing = true;
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await _settle(tester);
      expect(_state(tester).isListening, isTrue);
      await tester.pump(const Duration(seconds: 2));
      expect(mic.open, isTrue);
      _notifier(tester).stopListening();
      await _settle(tester);
    });

    testWidgets('left just as a tapped string starts: the mic stays off',
        (tester) async {
      await tester.pumpWidget(_app({}));
      await _settle(tester);
      await _notifier(tester).startListening();
      final tone = _notifier(tester)
          .playReferenceString(HarpPresets.leverHarp(34).first);
      await _leave(tester);
      await tone;
      await tester.pump(const Duration(seconds: 2));
      expect(mic.open, isFalse);
      await _comeBack(tester);
      expect(mic.open, isTrue);
      _notifier(tester).stopListening();
      await _settle(tester);
    });

    testWidgets('comes back idle when music has started', (tester) async {
      await tester.pumpWidget(_app({}));
      await _settle(tester);
      await _notifier(tester).startListening();
      await _leave(tester);
      output.playing = true;
      await _comeBack(tester);
      expect(mic.open, isFalse);
      expect(_state(tester).isListening, isFalse);
    });

    testWidgets('comes back on a call: idle, no alert', (tester) async {
      await tester.pumpWidget(_app({}));
      await _settle(tester);
      await _notifier(tester).startListening();
      await _leave(tester);
      await _comeBack(tester);
      mic.frames!.addError(const PitchServiceError(
          isPermissionError: false, message: 'x', kind: MicErrorKind.busy));
      await _settle(tester);
      expect(_state(tester).isListening, isFalse);
      expect(find.text(l10n.errorMicBusyTitle), findsNothing);
    });

    testWidgets('left again before the checks are done: the mic stays off',
        (tester) async {
      await tester.pumpWidget(_app({}));
      await _settle(tester);
      await _notifier(tester).startListening();
      await _leave(tester);
      mic.holdCheck = Completer();
      await _comeBack(tester);
      await _leave(tester);
      mic.holdCheck!.complete(true);
      mic.holdCheck = null;
      await _settle(tester);
      expect(mic.open, isFalse);
      await _comeBack(tester);
      expect(mic.open, isTrue);
      _notifier(tester).stopListening();
    });

    testWidgets('stopped, back within 10 minutes: still stopped; later: opens',
        (tester) async {
      await tester.pumpWidget(_app(_known));
      await _settle(tester);
      _notifier(tester).stopListening();
      await _leave(tester);
      now = now.add(const Duration(minutes: 9));
      await _comeBack(tester);
      expect(_state(tester).isListening, isFalse);
      await _leave(tester);
      now = now.add(const Duration(minutes: 10));
      await _comeBack(tester);
      expect(_state(tester).isListening, isTrue);
      _notifier(tester).stopListening();
    });
  });

  group('the one-time note', () {
    testWidgets('shows once, before the tuning reminder', (tester) async {
      await tester.pumpWidget(_app(_tuned));
      await _settle(tester);
      expect(find.text(l10n.listenOnOpenSnack), findsNothing,
          reason: 'only once the mic works');
      expect(find.text(l10n.reminderLeverSnack), findsNothing);
      mic.frames!.add(null);
      await _settle(tester);
      expect(find.text(l10n.listenOnOpenSnack), findsOneWidget);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getBool('tuner_listen_on_open_note_seen'), isTrue);

      await tester.pump(const Duration(seconds: 8));
      await _settle(tester);
      expect(find.text(l10n.listenOnOpenSnack), findsNothing);
      expect(find.text(l10n.reminderLeverSnack), findsOneWidget);
      _notifier(tester).stopListening();
      await _settle(tester);
    });

    testWidgets('its button opens Settings at the switch, which turns it off',
        (tester) async {
      await tester.pumpWidget(_app(_tuned));
      await _settle(tester);
      mic.frames!.add(null);
      await _settle(tester);
      await tester.tap(find.text(l10n.settingsTitle).last);
      await _settle(tester);
      await tester.pump(const Duration(seconds: 3));
      final row = find.text(l10n.settingsListenOnOpenToggle);
      expect(row.hitTestable(), findsOneWidget);
      await tester.tap(row);
      await _settle(tester);
      expect(_state(tester).listenOnOpen, isFalse);
      expect(_state(tester).isListening, isTrue,
          reason: 'applies from the next open');
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getBool('tuner_listen_on_open'), isFalse);
      _notifier(tester).stopListening();
      await _settle(tester);
    });

    testWidgets('not on later opens', (tester) async {
      await tester.pumpWidget(_app(_known));
      await _settle(tester);
      mic.frames!.add(null);
      await _settle(tester);
      expect(find.text(l10n.listenOnOpenSnack), findsNothing);
      expect(find.text(l10n.reminderLeverSnack), findsOneWidget);
      _notifier(tester).stopListening();
      await _settle(tester);
    });
  });

  testWidgets('the first string in tune is remembered', (tester) async {
    await tester.pumpWidget(_app({'tuner_harp_type': 'none'}));
    await _settle(tester);
    await _notifier(tester).startListening();
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool('tuner_has_tuned'), isNull);
    for (var i = 0; i < 12; i++) {
      mic.frames!.add(_a4);
    }
    await _settle(tester);
    expect(_state(tester).cents!.abs(), lessThan(1));
    expect(prefs.getBool('tuner_has_tuned'), isTrue);
    _notifier(tester).stopListening();
  });

  group('analytics', () {
    late _Sink sink;
    late TuningAnalytics analytics;
    const idle = TunerState(selectedHarp: HarpType.leverHarp);
    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      sink = _Sink();
      AnalyticsService.instance.sinkForTest = sink;
      analytics = TuningAnalytics();
    });
    tearDown(() => AnalyticsService.instance.sinkForTest = null);

    test('an automatic start is a session only from the first pitch', () {
      final on = idle.copyWith(isListening: true, autoStarted: true);
      analytics.observe(idle, on);
      analytics.suspend();
      analytics.resume(on);
      expect(sink.named('tuning_start'), isEmpty);
      final heard = on.copyWith(detectedHz: 440, cents: 30);
      analytics.observe(on, heard);
      expect(sink.named('tuning_start').single['start'], 'auto');
      analytics.observe(heard, idle);
      expect(sink.named('tuning_end').single['outcome'], 'heard');
    });

    test('one nobody used leaves nothing', () {
      final on = idle.copyWith(isListening: true, autoStarted: true);
      analytics.observe(idle, on);
      analytics.observe(on, idle);
      expect(sink.events.where((e) => e.$1.startsWith('tuning')), isEmpty);
    });

    test('the Start key: from the tap, as before', () {
      analytics.observe(idle, idle.copyWith(isListening: true));
      expect(sink.named('tuning_start').single['start'], 'tap');
    });
  });

  group('AudioOutputService.isOtherAudioPlaying', () {
    const channel = MethodChannel('com.harptuner/audio_output');
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    tearDown(() => messenger.setMockMethodCallHandler(channel, null));

    for (final playing in [true, false]) {
      test('answers $playing', () async {
        messenger.setMockMethodCallHandler(channel, (call) async {
          expect(call.method, 'isOtherAudioPlaying');
          return playing;
        });
        expect(await AudioOutputService().isOtherAudioPlaying(), playing);
      });
    }
    test('unknown counts as playing: never cut music on a guess', () async {
      expect(await AudioOutputService().isOtherAudioPlaying(), isTrue);
    });
  });

  for (final locale in AppLocalizations.supportedLocales) {
    testWidgets('idle text fits the Tuner layout: $locale', (tester) async {
      await tester.pumpWidget(MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: locale,
        home: Material(
          child: DeviceTuner(
            cents: null,
            noteName: null,
            activeString: null,
            isListening: false,
            isStale: false,
            harp: HarpType.leverHarp,
            leverStringCount: 34,
            a4Hz: 440,
            strings: const [],
            theme: TunerThemes.maple,
          ),
        ),
      ));
      final text = lookupAppLocalizations(locale).gaugeTapToBeginMsg;
      final paragraph =
          tester.renderObject<RenderParagraph>(find.text(text));
      expect(paragraph.didExceedMaxLines, isFalse);
    });
  }

  // The idle text names the Start key by its label, in every language, and
  // never by its picture.
  test('idle text names the Start key', () {
    for (final locale in AppLocalizations.supportedLocales) {
      final l = lookupAppLocalizations(locale);
      expect(l.gaugeTapToBeginMsg, contains(l.tunerStartBtn),
          reason: '$locale');
    }
  });
}
