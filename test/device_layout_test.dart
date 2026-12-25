import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:harp_tuner/data/harp_presets.dart';
import 'package:harp_tuner/l10n/app_localizations.dart';
import 'package:harp_tuner/models/harp_string_model.dart';
import 'package:harp_tuner/models/harp_type.dart';
import 'package:harp_tuner/providers/layout_provider.dart';
import 'package:harp_tuner/providers/tuner_provider.dart';
import 'package:harp_tuner/screens/tuner_screen.dart';
import 'package:harp_tuner/services/analytics_service.dart';
import 'package:harp_tuner/services/tone_player_service.dart';
import 'package:harp_tuner/theme/app_theme.dart';
import 'package:harp_tuner/theme/device_finish.dart';
import 'package:harp_tuner/theme/theme_provider.dart';
import 'package:harp_tuner/widgets/device_tuner.dart';
import 'package:harp_tuner/widgets/lever_layout_controls.dart';
import 'package:harp_tuner/widgets/note_text.dart';
import 'package:harp_tuner/widgets/settings_display.dart';
import 'package:harp_tuner/widgets/string_visualizer.dart';
import 'package:harp_tuner/widgets/tuner_gauge.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/fake_screen_wake.dart';

// ignore_for_file: invalid_use_of_visible_for_testing_member

class _RecordingSink implements AnalyticsSink {
  final events = <(String, Map<String, Object>)>[];
  final props = <String, String?>{};

  /// The user properties each event was last sent with.
  final propsAt = <String, Map<String, String?>>{};

  @override
  Future<void> logEvent(String name, Map<String, Object> params) async {
    events.add((name, params));
    propsAt[name] = {...props};
  }

  @override
  Future<void> setUserProperty(String name, String? value) async =>
      props[name] = value;

  @override
  Future<void> setCollectionEnabled(bool e) async {}

  List<String> get names => events.map((e) => e.$1).toList();
  Map<String, Object> last(String name) =>
      events.lastWhere((e) => e.$1 == name).$2;
}

/// Records which tones were asked to be synthesised; never synthesises.
class _RecordingTonePlayer extends TonePlayerService {
  final precomputed = <double>[];

  @override
  void precompute(List<double> frequencies) => precomputed.addAll(frequencies);

  @override
  Future<void> stop() async {}
}

/// The real TunerNotifier with a recording tone player.
class _ToneTuner extends TunerNotifier {
  final player = _RecordingTonePlayer();

  @override
  TunerState build() {
    final s = super.build();
    injectServicesForTest(tonePlayer: player, screenWake: FakeScreenWake());
    return s;
  }
}

/// A tuner that never touches the mic: records key presses instead.
class _StubTuner extends TunerNotifier {
  int listenToggles = 0;
  final played = <String>[];
  bool muted = false;

  @override
  TunerState build() => const TunerState(selectedHarp: HarpType.leverHarp);

  @override
  void toggleListening() {
    listenToggles++;
    state = state.copyWith(isListening: !state.isListening);
  }

  @override
  Future<void> setTunerMode(TunerMode mode) async =>
      state = state.copyWith(tunerMode: mode);

  int precomputes = 0;

  @override
  void precomputeReferenceTones() => precomputes++;

  @override
  Future<void> playReferenceString(HarpStringModel string) async =>
      played.add(string.label);

  @override
  Future<bool> isOutputMuted() async => muted;
}

Widget _screen({
  Map<String, Object> prefs = const {},
  _StubTuner? tuner,
  TunerThemeData? theme,
  InstallCohort? cohort,
}) {
  SharedPreferences.setMockInitialValues(prefs);
  return ProviderScope(
    overrides: [
      tunerProvider.overrideWith(() => tuner ?? _StubTuner()),
      if (theme != null) startupThemeProvider.overrideWithValue(theme),
      if (cohort != null) startupCohortProvider.overrideWithValue(cohort),
    ],
    child: const MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      locale: Locale('en'),
      home: TunerScreen(),
    ),
  );
}

Widget _device(
  TunerThemeData theme, {
  double? cents,
  HarpType? harp,
  ValueChanged<SettingsSection>? onSettingsSection,
}) {
  final strings = harp == null
      ? const <Never>[]
      : HarpPresets.stringsFor(harp);
  return MaterialApp(
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    locale: const Locale('en'),
    home: Scaffold(
      body: DeviceTuner(
        cents: cents,
        noteName: cents == null ? null : '3A♭',
        isListening: cents != null,
        isStale: false,
        harp: harp,
        leverStringCount: 34,
        a4Hz: 440,
        strings: strings,
        activeString: null,
        onSettingsSection: onSettingsSection,
        theme: theme,
      ),
    ),
  );
}

// The listen buttons pulse forever (classic while listening, the device's
// Start key while idle), so pumpAndSettle never settles.
Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 6; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

// A string label on screen in the rail.
Finder _railLabel() => find
    .descendant(
        of: find.byType(StringVisualizer), matching: find.byType(NoteText))
    .hitTestable()
    .first;

void main() {
  late _RecordingSink sink;

  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  setUp(() {
    sink = _RecordingSink();
    AnalyticsService.instance.sinkForTest = sink;
  });

  tearDown(() {
    AnalyticsService.instance.sinkForTest = null;
    LayoutNotifier.offerEnabled = false;
  });

  // ── Themes ─────────────────────────────────────────────────────────────────

  group('device themes', () {
    test('every theme has its own device finish', () {
      for (final t in TunerThemes.all) {
        expect(DeviceFinishes.byId[t.id], isNotNull, reason: t.id);
        expect(t.device, same(DeviceFinishes.byId[t.id]));
      }
    });

    test('only wood themes get a grained case', () {
      for (final t in TunerThemes.all) {
        expect(t.device.grain, t.isWood, reason: t.id);
      }
    });

    test('key lettering reads on its key in every theme', () {
      double contrast(Color a, Color b) {
        final (x, y) = (a.computeLuminance(), b.computeLuminance());
        return ((x > y ? x : y) + 0.05) / ((x > y ? y : x) + 0.05);
      }

      // 3:1, the WCAG minimum for large bold text, against the middle of the
      // raised key's face, where the lettering sits.
      for (final t in TunerThemes.all) {
        final f = t.device;
        final face = f.keyUp.colors[1];
        expect(contrast(f.iconLit, face), greaterThanOrEqualTo(3),
            reason: '${t.id} Start');
        expect(contrast(f.iconOff, face), greaterThanOrEqualTo(3),
            reason: '${t.id} setting keys');
      }
    });

    test('Cobalt and Charcoal pair in the dark-mode switch', () {
      expect(TunerThemes.cobalt.brightness, Brightness.light);
      expect(TunerThemes.charcoal.brightness, Brightness.dark);
      expect(TunerThemes.darkModePairs['cobalt'], TunerThemes.charcoal);
      expect(TunerThemes.darkModePairs['charcoal'], TunerThemes.cobalt);
      // Every theme has a partner of the other brightness.
      for (final t in TunerThemes.all) {
        expect(TunerThemes.darkModePairs[t.id]!.brightness,
            isNot(t.brightness), reason: t.id);
      }
    });
  });

  // ── Theme analytics ────────────────────────────────────────────────────────

  group('theme_changed', () {
    Future<ProviderContainer> launch() async {
      SharedPreferences.setMockInitialValues({'theme_id': 'linen'});
      final c = ProviderContainer(overrides: [
        startupThemeProvider.overrideWithValue(TunerThemes.linen),
      ]);
      addTearDown(c.dispose);
      return c;
    }

    test('picker change logs theme, from and source', () async {
      final c = await launch();
      await c.read(tunerThemeProvider.notifier).setTheme(TunerThemes.cobalt);
      expect(sink.last('theme_changed'),
          {'theme': 'cobalt', 'from': 'linen', 'source': 'picker'});
      expect(sink.props['theme'], 'cobalt');
    });

    test('dark-mode switch logs source dark_mode', () async {
      final c = await launch();
      await c.read(tunerThemeProvider.notifier).toggleDarkMode();
      expect(sink.last('theme_changed'),
          {'theme': 'blueprint', 'from': 'linen', 'source': 'dark_mode'});
    });

    test('picking the current theme logs nothing', () async {
      final c = await launch();
      await c.read(tunerThemeProvider.notifier).setTheme(TunerThemes.linen);
      expect(sink.names, isNot(contains('theme_changed')));
    });
  });

  group('theme_in_use', () {
    tearDown(() => ThemeNotifier.clock = DateTime.now);

    int reports() => sink.names.where((n) => n == 'theme_in_use').length;

    testWidgets('opening the app reports the theme without tuning or switching',
        (tester) async {
      await tester.pumpWidget(_screen(theme: TunerThemes.walnut));
      await _settle(tester);
      expect(sink.last('theme_in_use'), {'theme': 'walnut'});
      expect(sink.props['theme'], 'walnut');
      expect(sink.names, isNot(contains('tuning_start')));
    });

    testWidgets('it carries the saved layout and the cohort', (tester) async {
      await tester.pumpWidget(_screen(
          theme: TunerThemes.maple,
          prefs: {'ui_device_layout': true, 'install_cohort': 'upgrade'}));
      await _settle(tester);
      expect(sink.names, contains('theme_in_use'));
      expect(sink.propsAt['theme_in_use'], containsPair('layout', 'device'));
      expect(sink.propsAt['theme_in_use'],
          containsPair('install_cohort', 'upgrade'));
      expect(sink.names, isNot(contains('tuning_start')));
    });

    testWidgets('coming back reports again only on a new day', (tester) async {
      var now = DateTime(2026, 12, 22, 9);
      ThemeNotifier.clock = () => now;
      Future<void> leaveAndReturn() async {
        for (final s in [
          AppLifecycleState.inactive,
          AppLifecycleState.hidden,
          AppLifecycleState.paused,
          AppLifecycleState.hidden,
          AppLifecycleState.inactive,
          AppLifecycleState.resumed,
        ]) {
          tester.binding.handleAppLifecycleStateChanged(s);
        }
        await _settle(tester);
      }

      await tester.pumpWidget(_screen(theme: TunerThemes.maple));
      await _settle(tester);
      now = DateTime(2026, 12, 22, 21);
      await leaveAndReturn();
      expect(reports(), 1);

      now = DateTime(2026, 12, 23, 8);
      await leaveAndReturn();
      expect(reports(), 2);
    });

    test('waits for the saved theme when startup could not resolve it',
        () async {
      SharedPreferences.setMockInitialValues({'theme_id': 'void'});
      final c = ProviderContainer();
      addTearDown(c.dispose);
      await c.read(tunerThemeProvider.notifier).reportInUse();
      expect(sink.last('theme_in_use'), {'theme': 'void'});
    });

    test('nothing while stats are off, reported once they are on', () async {
      final c = ProviderContainer(overrides: [
        startupThemeProvider.overrideWithValue(TunerThemes.milk),
      ]);
      addTearDown(c.dispose);
      final notifier = c.read(tunerThemeProvider.notifier);
      await AnalyticsService.instance.setEnabled(false);
      await notifier.reportInUse();
      expect(reports(), 0);
      await AnalyticsService.instance.setEnabled(true);
      await notifier.reportInUse();
      expect(sink.last('theme_in_use'), {'theme': 'milk'});
    });
  });

  // ── Layout provider ────────────────────────────────────────────────────────

  group('LayoutNotifier', () {
    Future<ProviderContainer> launch(Map<String, Object> prefs) async {
      SharedPreferences.setMockInitialValues(prefs);
      final c = ProviderContainer();
      addTearDown(c.dispose);
      c.read(layoutProvider);
      await Future<void>.delayed(const Duration(milliseconds: 20));
      return c;
    }

    test('defaults to the classic layout', () async {
      final c = await launch({});
      expect(c.read(layoutProvider).layout, TunerLayout.classic);
    });

    test('loads a saved device layout', () async {
      final c = await launch({LayoutNotifier.kDeviceLayoutKey: true});
      expect(c.read(layoutProvider).isDevice, isTrue);
    });

    test('offer is due once per install', () async {
      LayoutNotifier.offerEnabled = true;
      var c = await launch({});
      expect(c.read(layoutProvider).offerDue, isTrue);
      await c.read(layoutProvider.notifier).markOfferSeen();
      expect(c.read(layoutProvider).offerDue, isFalse);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getBool(LayoutNotifier.kOfferSeenKey), isTrue);

      c = await launch({LayoutNotifier.kOfferSeenKey: true});
      expect(c.read(layoutProvider).offerDue, isFalse);
    });

    test('a new install starts in the device layout, with no offer or picker',
        () async {
      LayoutNotifier.offerEnabled = true;
      final c = await launch({kInstallCohortKey: 'new'});
      final s = c.read(layoutProvider);
      expect(s.layout, TunerLayout.device);
      expect(s.cohort, InstallCohort.fresh);
      expect(s.offerDue, isFalse);
      expect(s.canPickLayout, isFalse);
    });

    test('an upgrade keeps classic, the offer and the picker', () async {
      LayoutNotifier.offerEnabled = true;
      final c = await launch({kInstallCohortKey: 'upgrade'});
      final s = c.read(layoutProvider);
      expect(s.layout, TunerLayout.classic);
      expect(s.offerDue, isTrue);
      expect(s.canPickLayout, isTrue);
    });

    test('the startup cohort applies before prefs load', () {
      SharedPreferences.setMockInitialValues({});
      final c = ProviderContainer(overrides: [
        startupCohortProvider.overrideWithValue(InstallCohort.fresh),
      ]);
      addTearDown(c.dispose);
      expect(c.read(layoutProvider).isDevice, isTrue);
    });

    test('setLayout saves and logs layout_changed', () async {
      final c = await launch({});
      await c.read(layoutProvider.notifier).setLayout(TunerLayout.device);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getBool(LayoutNotifier.kDeviceLayoutKey), isTrue);
      expect(sink.last('layout_changed'),
          {'layout': 'device', 'source': 'settings'});
      expect(sink.props['layout'], 'device');
    });
  });

  group('resolveInstallCohort', () {
    Future<bool?> fresh() async => false;
    Future<bool?> updated() async => true;
    Future<bool?> unknown() async => null;

    Future<InstallCohort> resolve(
      Map<String, Object> prefs,
      UpgradeProbe probe,
    ) async {
      SharedPreferences.setMockInitialValues(prefs);
      return resolveInstallCohort(isUpgrade: probe);
    }

    test('a fresh install is new, and that is saved', () async {
      expect(await resolve({}, fresh), InstallCohort.fresh);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString(kInstallCohortKey), 'new');
      // Later launches keep it, even once the platform reports an update.
      expect(await resolveInstallCohort(isUpgrade: updated),
          InstallCohort.fresh);
    });

    test('only a new install is due the instrument question', () async {
      Future<Object?> due() async => (await SharedPreferences.getInstance())
          .get(kInstrumentQuestionDueKey);
      await resolve({}, fresh);
      expect(await due(), isTrue);
      await resolve({}, updated);
      expect(await due(), isNull);
      // A new install of a release from before the question: not asked.
      await resolve({kInstallCohortKey: 'new'}, updated);
      expect(await due(), isNull);
    });

    test('an install the platform reports updated is an upgrade', () async {
      expect(await resolve({}, updated), InstallCohort.upgrade);
    });

    test('unknown counts as an upgrade', () async {
      expect(await resolve({}, unknown), InstallCohort.upgrade);
    });

    test('prefs from a 1.x release mean an upgrade, whatever the platform says',
        () async {
      expect(await resolve({'theme_id': 'linen'}, fresh),
          InstallCohort.upgrade);
      expect(await resolve({'tuner_a4_hz': 442.0}, fresh),
          InstallCohort.upgrade);
    });

    test('runs before the theme, which then writes theme_id', () async {
      SharedPreferences.setMockInitialValues({});
      expect(await resolveInstallCohort(isUpgrade: fresh), InstallCohort.fresh);
      expect(await resolveStartupTheme(isUpgrade: fresh), TunerThemes.maple);
      expect(await resolveInstallCohort(isUpgrade: fresh), InstallCohort.fresh);
    });
  });

  // ── Device widget ──────────────────────────────────────────────────────────

  group('DeviceTuner renders', () {
    for (final theme in TunerThemes.all) {
      testWidgets(theme.id, (tester) async {
        for (final cents in [2.0, -30.0, 30.0, null]) {
          await tester.pumpWidget(
              _device(theme, cents: cents, harp: HarpType.leverHarp));
          await _settle(tester);
          expect(tester.takeException(), isNull,
              reason: '${theme.id} cents=$cents');
        }
        await tester.pumpWidget(_device(theme, cents: 2));
        await _settle(tester);
        expect(tester.takeException(), isNull, reason: '${theme.id} no harp');
      });
    }

    testWidgets('no instrument: no string rail', (tester) async {
      await tester.pumpWidget(_device(TunerThemes.linen, cents: 2));
      await _settle(tester);
      expect(find.byType(StringVisualizer), findsNothing);
      expect(find.text('None'), findsOneWidget);
    });

    testWidgets('lever harp: rail, labelled Stop key and settings key',
        (tester) async {
      await tester.pumpWidget(
          _device(TunerThemes.maple, cents: 2, harp: HarpType.leverHarp));
      await _settle(tester);
      expect(find.byType(StringVisualizer), findsOneWidget);
      // Instrument and A4 are keys that print their value, like the
      // classic layout's cards.
      expect(find.text('HARP'), findsOneWidget);
      expect(find.text('Lever · 34'), findsOneWidget);
      // The calibration reads as a frequency, not "A4 440" (a note name),
      // and the screen has no detected-Hz readout.
      expect(find.text('A4'), findsOneWidget);
      expect(find.text('440 Hz'), findsOneWidget);
      expect(find.textContaining('A4 '), findsNothing);
      expect(find.textContaining('Hz'), findsOneWidget);
      expect(find.bySemanticsLabel('HARP, Lever · 34'), findsOneWidget);
      expect(find.bySemanticsLabel('A4, 440 Hz'), findsOneWidget);
      expect(find.text('Stop'), findsOneWidget);
      expect(find.byIcon(Icons.settings_rounded), findsOneWidget);
      // No mode annunciators and no reference key: there are no modes.
      expect(find.text('AUTO'), findsNothing);
      expect(find.byIcon(Icons.volume_up_rounded), findsNothing);
    });

    testWidgets('instrument and A4 keys open settings at their section',
        (tester) async {
      final opened = <SettingsSection>[];
      await tester.pumpWidget(_device(TunerThemes.walnut,
          harp: HarpType.pedalHarp, onSettingsSection: opened.add));
      await _settle(tester);
      await tester.tap(find.text('Pedal'));
      await tester.tap(find.text('440 Hz'));
      expect(opened, [SettingsSection.instrument, SettingsSection.a4]);
    });

    testWidgets('the idle halo animates, but not under reduced motion',
        (tester) async {
      await tester.pumpWidget(_device(TunerThemes.linen));
      await tester.pump(const Duration(milliseconds: 100));
      expect(tester.hasRunningAnimations, isTrue);

      await tester.pumpWidget(MediaQuery(
        data: const MediaQueryData(disableAnimations: true),
        child: _device(TunerThemes.linen),
      ));
      await tester.pump(const Duration(milliseconds: 100));
      expect(tester.hasRunningAnimations, isFalse);
    });

    testWidgets('idle: the Start key is labelled', (tester) async {
      await tester.pumpWidget(_device(TunerThemes.linen));
      await _settle(tester);
      expect(find.text('Start Tuning'), findsOneWidget);
      expect(find.byIcon(Icons.mic_rounded), findsOneWidget);
    });
  });

  // ── Screen ─────────────────────────────────────────────────────────────────

  group('TunerScreen device layout', () {
    testWidgets('saved device layout replaces the gauge', (tester) async {
      await tester.pumpWidget(
          _screen(prefs: {LayoutNotifier.kDeviceLayoutKey: true}));
      await _settle(tester);
      expect(find.byType(DeviceTuner), findsOneWidget);
      expect(find.byType(TunerGauge), findsNothing);
    });

    testWidgets('Start key starts and stops listening', (tester) async {
      final tuner = _StubTuner();
      await tester.pumpWidget(_screen(
          prefs: {LayoutNotifier.kDeviceLayoutKey: true}, tuner: tuner));
      await _settle(tester);

      await tester.tap(find.text('Start Tuning'));
      await _settle(tester);
      expect(tuner.listenToggles, 1);
      expect(find.text('Stop'), findsOneWidget);

      await tester.tap(find.text('Stop'));
      await _settle(tester);
      expect(tuner.listenToggles, 2);
      expect(find.text('Start Tuning'), findsOneWidget);
    });

    // The tuning reminder floats up from the bottom while listening and
    // stays until dismissed: it must not cover any key.
    for (final size in const [
      Size(360, 640), // 16:9 Android
      Size(393, 852), // iPhone
      Size(412, 915), // tall Android
      Size(1024, 1366), // iPad
    ]) {
      testWidgets('the tuning reminder leaves every key clear at $size',
          (tester) async {
        tester.view.physicalSize = size * 3;
        tester.view.devicePixelRatio = 3;
        addTearDown(tester.view.reset);
        final tuner = _StubTuner();
        await tester.pumpWidget(_screen(
            prefs: {LayoutNotifier.kDeviceLayoutKey: true}, tuner: tuner));
        await _settle(tester);
        await tester.tap(find.text('Start Tuning'));
        await _settle(tester);

        final card = tester.getRect(find
            .descendant(
                of: find.byType(SnackBar), matching: find.byType(Material))
            .first);
        for (final key in [
          'Stop',
          'HARP, Lever · 34',
          'A4, 440 Hz',
          'Settings',
        ]) {
          final rect = tester.getRect(find.bySemanticsLabel(key));
          expect(rect.bottom, lessThanOrEqualTo(card.top),
              reason: '$key at $size');
        }
      });
    }

    testWidgets('tapping a string plays it, with no mode to switch',
        (tester) async {
      final tuner = _StubTuner();
      await tester.pumpWidget(_screen(
          prefs: {LayoutNotifier.kDeviceLayoutKey: true}, tuner: tuner));
      await _settle(tester);

      final label = _railLabel();
      await tester.tap(label);
      await _settle(tester);
      expect(tuner.played, [tester.widget<NoteText>(label).text]);
      expect(tuner.state.tunerMode, TunerMode.auto);
      expect(tuner.precomputes, 1);
    });

    testWidgets('the rail lights the tapped string while its tone sounds',
        (tester) async {
      final tuner = _StubTuner();
      await tester.pumpWidget(_screen(
          prefs: {LayoutNotifier.kDeviceLayoutKey: true}, tuner: tuner));
      await _settle(tester);

      await tester.tap(_railLabel());
      await _settle(tester);
      var rail = tester.widget<StringVisualizer>(find.byType(StringVisualizer));
      expect(rail.activeString?.label, tuner.played.single);
      expect(rail.centreActive, isFalse,
          reason: 'a tapped string stays under the finger');

      // Detection resuming hands the rail back to the detected string.
      tuner.state = tuner.state.copyWith(detectedHz: 440, cents: 0);
      await _settle(tester);
      rail = tester.widget<StringVisualizer>(find.byType(StringVisualizer));
      expect(rail.activeString?.label, isNot(tuner.played.single));

      tuner.state = tuner.state.copyWith(clearPitch: true);
      await tester.pump(const Duration(seconds: 2));
      await _settle(tester);
      rail = tester.widget<StringVisualizer>(find.byType(StringVisualizer));
      expect(rail.activeString, isNull);
      expect(rail.centreActive, isTrue,
          reason: 'a detected string is centred');
    });

    testWidgets('reference mode set while in the device layout is left',
        (tester) async {
      final tuner = _StubTuner();
      await tester.pumpWidget(_screen(
          prefs: {LayoutNotifier.kDeviceLayoutKey: true}, tuner: tuner));
      await _settle(tester);
      await tuner.setTunerMode(TunerMode.reference);
      await _settle(tester);
      expect(tuner.state.tunerMode, TunerMode.auto);
    });

    testWidgets('screen readers hear that a string plays when tapped',
        (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(_screen(
          prefs: {LayoutNotifier.kDeviceLayoutKey: true}, tuner: _StubTuner()));
      await _settle(tester);
      final cell = find
          .ancestor(
            of: _railLabel(),
            matching: find.byWidgetPredicate(
                (w) => w is Semantics && (w.properties.button ?? false)),
          )
          .first;
      expect(
        tester.getSemantics(cell),
        containsSemantics(
            isButton: true, hasTapAction: true, onTapHint: 'play this string'),
      );
      handle.dispose();
    });

    testWidgets('a muted tap says to turn the volume up', (tester) async {
      final tuner = _StubTuner()..muted = true;
      await tester.pumpWidget(_screen(
          prefs: {LayoutNotifier.kDeviceLayoutKey: true}, tuner: tuner));
      await _settle(tester);

      await tester.tap(_railLabel());
      await _settle(tester);
      expect(find.byIcon(Icons.volume_off), findsOneWidget);
      await tester.pump(const Duration(seconds: 5));
      await _settle(tester);
    });

    testWidgets('switching to the device layout leaves reference mode',
        (tester) async {
      final tuner = _StubTuner();
      await tester.pumpWidget(_screen(tuner: tuner));
      await _settle(tester);
      await tuner.setTunerMode(TunerMode.reference);
      await _settle(tester);

      final container = ProviderScope.containerOf(
          tester.element(find.byType(TunerScreen)));
      await container
          .read(layoutProvider.notifier)
          .setLayout(TunerLayout.device);
      await _settle(tester);
      expect(find.byType(DeviceTuner), findsOneWidget);
      expect(tuner.state.tunerMode, TunerMode.auto);
    });

    testWidgets('the layout picker is the first thing in Settings, both ways',
        (tester) async {
      final semantics = tester.ensureSemantics();
      await tester.pumpWidget(_screen());
      await _settle(tester);
      expect(find.byType(TunerGauge), findsOneWidget);

      // Classic: the settings pill opens the sheet with both layouts in view
      // at the top, above the instrument.
      await tester.tap(find.text('Settings'));
      await _settle(tester);
      expect(find.text('Layout'), findsOneWidget);
      expect(tester.getTopLeft(find.text('Layout')).dy,
          lessThan(tester.getTopLeft(find.text('Instrument')).dy));
      final classic = find.bySemanticsLabel('Classic');
      final device = find.bySemanticsLabel('Tuner');
      expect(tester.getSemantics(classic), containsSemantics(isSelected: true));
      await tester.tap(find.text('Tuner'));
      await _settle(tester);
      expect(sink.last('layout_changed'),
          {'layout': 'device', 'source': 'settings'});
      expect(tester.getSemantics(device), containsSemantics(isSelected: true));

      Navigator.of(tester.element(find.text('Layout'))).pop();
      await _settle(tester);
      expect(find.byType(DeviceTuner), findsOneWidget);

      // Device: the settings key opens the sheet on the same picker, so the
      // way back is one tap away, no scrolling.
      await tester.tap(find.byIcon(Icons.settings_rounded));
      await _settle(tester);
      final back = find.text('Classic');
      expect(tester.getBottomLeft(back).dy,
          lessThanOrEqualTo(tester.view.physicalSize.height /
              tester.view.devicePixelRatio));
      await tester.tap(back);
      await _settle(tester);
      expect(sink.last('layout_changed'),
          {'layout': 'classic', 'source': 'settings'});
      Navigator.of(tester.element(find.text('Layout'))).pop();
      await _settle(tester);
      expect(find.byType(TunerGauge), findsOneWidget);
      semantics.dispose();
    });
  });

  group('new install (2.0.0+)', () {
    setUp(() => LayoutNotifier.offerEnabled = true);

    testWidgets('opens on the device layout with no offer', (tester) async {
      await tester.pumpWidget(_screen(cohort: InstallCohort.fresh));
      await _settle(tester);
      expect(find.byType(DeviceTuner), findsOneWidget);
      expect(find.byType(TunerGauge), findsNothing);
      expect(find.text('Meet the new layout'), findsNothing);
      expect(sink.names, isNot(contains('layout_offer_shown')));
    });

    testWidgets('Settings has no layout picker', (tester) async {
      await tester.pumpWidget(_screen(cohort: InstallCohort.fresh));
      await _settle(tester);
      await tester.tap(find.byIcon(Icons.settings_rounded));
      await _settle(tester);
      expect(find.text('Instrument'), findsWidgets);
      expect(find.text('Layout'), findsNothing);
      expect(find.text('Classic'), findsNothing);
    });

    testWidgets('tuning start logs the install cohort', (tester) async {
      await tester.pumpWidget(_screen(cohort: InstallCohort.fresh));
      await _settle(tester);
      await tester.tap(find.text('Start Tuning'));
      await _settle(tester);
      expect(sink.props['install_cohort'], 'new');
      expect(sink.props['layout'], 'device');
    });

    testWidgets('an upgrade logs its cohort too', (tester) async {
      LayoutNotifier.offerEnabled = false;
      await tester.pumpWidget(_screen(
          prefs: {LayoutNotifier.kDeviceLayoutKey: true},
          cohort: InstallCohort.upgrade));
      await _settle(tester);
      await tester.tap(find.text('Start Tuning'));
      await _settle(tester);
      expect(sink.props['install_cohort'], 'upgrade');
    });
  });

  // ── Instrument question ────────────────────────────────────────────────────

  group('instrument question', () {
    const title = 'Select your instrument';
    const note = 'Change your instrument anytime with the HARP key '
        'or in Settings.';
    const save = 'Save settings';

    // The real notifier: the question comes from prefs and its answer is
    // saved there.
    Future<ProviderContainer> launch(
      WidgetTester tester, {
      Map<String, Object> prefs = const {
        kInstrumentQuestionDueKey: true,
        'tuner_usage_stats_notice_seen': true,
      },
      Locale locale = const Locale('en'),
      InstallCohort cohort = InstallCohort.fresh,
    }) async {
      SharedPreferences.setMockInitialValues(prefs);
      final c = ProviderContainer(overrides: [
        tunerProvider.overrideWith(_ToneTuner.new),
        startupCohortProvider.overrideWithValue(cohort),
      ]);
      addTearDown(c.dispose);
      await tester.pumpWidget(UncontrolledProviderScope(
        container: c,
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: locale,
          home: const TunerScreen(),
        ),
      ));
      await _settle(tester);
      return c;
    }

    Future<SharedPreferences> prefs() => SharedPreferences.getInstance();
    bool glowing(WidgetTester tester) => tester
        .widget<DeviceTuner>(find.byType(DeviceTuner))
        .highlightInstrument;

    for (final (label, choice, harp, saved) in [
      ('Lever Harp', 'lever', HarpType.leverHarp, 'leverHarp'),
      ('Pedal Harp', 'pedal', HarpType.pedalHarp, 'pedalHarp'),
      ('Another instrument', 'other', null, 'none'),
    ]) {
      testWidgets('"$label" sets it, then says where to change it',
          (tester) async {
        final c = await launch(tester);
        expect(find.text(title), findsOneWidget);
        expect(sink.names, contains('instrument_question_shown'));

        await tester.tap(find.text(label));
        await _settle(tester);
        // Only the lever harp has strings to set.
        expect(find.text('34 strings'),
            harp == HarpType.leverHarp ? findsOneWidget : findsNothing);
        // Nothing is saved before the button.
        expect((await prefs()).containsKey('tuner_harp_type'), isFalse);
        await tester.tap(find.text(save));
        await _settle(tester);
        expect(find.text(title), findsNothing);
        expect(c.read(tunerProvider).selectedHarp, harp);
        expect((await prefs()).getString('tuner_harp_type'), saved);
        expect((await prefs()).containsKey(kInstrumentQuestionDueKey), isFalse);
        expect(sink.last('instrument_question_answered'), {'choice': choice});

        // The note, with the instrument key glowing until it goes away.
        expect(find.text(note), findsOneWidget);
        expect(glowing(tester), isTrue);
        await tester.pump(const Duration(seconds: 9));
        await _settle(tester);
        expect(find.text(note), findsNothing);
        expect(glowing(tester), isFalse);
      });
    }

    testWidgets("the note's button opens Settings on the instrument",
        (tester) async {
      await launch(tester);
      await tester.tap(find.text('Pedal Harp'));
      await _settle(tester);
      await tester.tap(find.text(save));
      await _settle(tester);
      await tester.tap(find.descendant(
          of: find.byType(SnackBar), matching: find.text('Settings')));
      await _settle(tester);
      expect(find.text('Instrument').hitTestable(), findsOneWidget);
    });

    testWidgets('nothing is picked beforehand, so Save waits for an answer',
        (tester) async {
      final semantics = tester.ensureSemantics();
      final c = await launch(tester);
      await tester.tap(find.text(save));
      await _settle(tester);
      expect(find.text(title), findsOneWidget);
      expect(find.byIcon(Icons.radio_button_unchecked_rounded), findsNWidgets(3));
      expect(find.byIcon(Icons.check_circle_rounded), findsNothing);
      expect(sink.names, isNot(contains('instrument_question_answered')));

      // Screen readers can pick too, and hear what is picked.
      for (final name in ['Lever Harp', 'Pedal Harp']) {
        tester.semantics.tap(find.semantics.byLabel(name));
        await _settle(tester);
        expect(tester.getSemantics(find.bySemanticsLabel(name)),
            isSemantics(isSelected: true, isButton: true));
        expect(find.byIcon(Icons.check_circle_rounded), findsOneWidget);
        expect(find.byIcon(Icons.radio_button_unchecked_rounded), findsNWidgets(2));
      }
      expect(tester.getSemantics(find.bySemanticsLabel('Lever Harp')),
          isSemantics(isSelected: false));
      tester.semantics.tap(find.semantics.byLabel(save));
      await _settle(tester);
      expect(c.read(tunerProvider).selectedHarp, HarpType.pedalHarp);
      semantics.dispose();
    });

    group('lever harp setup', () {
      Future<ProviderContainer> openSetup(WidgetTester tester) async {
        final c = await launch(tester);
        await tester.tap(find.text('Lever Harp'));
        await _settle(tester);
        expect(find.text('34 strings'), findsOneWidget);
        return c;
      }

      Finder step(String which, int button) => find
          .descendant(
              of: find.byKey(ValueKey('lever-$which')),
              matching: find.byType(StepButton))
          .at(button);

      Future<void> setSlider(WidgetTester tester, int count) async {
        tester.widget<Slider>(find.byType(Slider)).onChanged!(count.toDouble());
        await _settle(tester);
      }

      testWidgets('the slider sets the string count', (tester) async {
        final c = await openSetup(tester);
        await setSlider(tester, 27);
        expect(find.text('27 strings'), findsOneWidget);
        // Nothing is saved before the button.
        expect(c.read(tunerProvider).leverStringCount, 34);
        await tester.tap(find.text(save));
        await _settle(tester);
        expect(c.read(tunerProvider).selectedHarp, HarpType.leverHarp);
        expect(c.read(tunerProvider).leverStringCount, 27);
        expect(c.read(tunerProvider).leverTopIndex, isNull);
        expect((await prefs()).getInt('tuner_lever_string_count'), 27);
        expect((await prefs()).containsKey('tuner_lever_top_index'), isFalse);
        expect(sink.last('lever_setup_answered'), {'choice': 'changed'});
        expect(find.text(note), findsOneWidget);
      });

      testWidgets('the arrows set the range, and the count follows',
          (tester) async {
        final c = await openSetup(tester);
        await tester.tap(step('highest', 0)); // E♭7 down to D7
        await _settle(tester);
        await tester.tap(step('lowest', 1)); // G2 up to A♭2
        await _settle(tester);
        expect(find.text('32 strings'), findsOneWidget);
        // The slider then keeps the picked top string, as in Settings.
        await setSlider(tester, 30);
        await tester.tap(find.text(save));
        await _settle(tester);
        expect(c.read(tunerProvider).leverStringCount, 30);
        expect(c.read(tunerProvider).leverTopIndex, 38);
        expect((await prefs()).getInt('tuner_lever_top_index'), 38);
      });

      testWidgets('screen readers adjust each end of the range by name',
          (tester) async {
        final semantics = tester.ensureSemantics();
        await openSetup(tester);
        final lowest = find.semantics.byLabel('Lowest string');
        expect(lowest.evaluate().single.value, '5G');
        tester.semantics.increase(lowest);
        await _settle(tester);
        expect(lowest.evaluate().single.value, '5A♭');
        expect(find.text('33 strings'), findsOneWidget);
        // E♭7 is the top of the pool: down only.
        final top = find.semantics
            .byLabel('Highest string')
            .evaluate()
            .single
            .getSemanticsData();
        expect(top.hasAction(SemanticsAction.decrease), isTrue);
        expect(top.hasAction(SemanticsAction.increase), isFalse);
        semantics.dispose();
      });

      testWidgets('saved as it was, it is the default lever harp',
          (tester) async {
        final c = await openSetup(tester);
        await tester.tap(find.text(save));
        await _settle(tester);
        expect(c.read(tunerProvider).selectedHarp, HarpType.leverHarp);
        expect(c.read(tunerProvider).leverStringCount, 34);
        expect(c.read(tunerProvider).leverTopIndex, isNull);
        expect(sink.last('lever_setup_answered'), {'choice': 'default'});
      });

      testWidgets('another pick closes it, and coming back keeps what was set',
          (tester) async {
        final c = await openSetup(tester);
        await setSlider(tester, 22);
        await tester.tap(find.text('Pedal Harp'));
        await _settle(tester);
        expect(find.byType(Slider), findsNothing);
        await tester.tap(find.text('Lever Harp'));
        await _settle(tester);
        expect(find.text('22 strings'), findsOneWidget);
        await tester.tap(find.text('Another instrument'));
        await _settle(tester);
        await tester.tap(find.text(save));
        await _settle(tester);
        // The strings belong to the lever harp only.
        expect(c.read(tunerProvider).selectedHarp, isNull);
        expect(c.read(tunerProvider).leverStringCount, 34);
        expect(sink.names, isNot(contains('lever_setup_answered')));
      });

      testWidgets('starts at the strings Settings already set', (tester) async {
        final c = await launch(tester, prefs: {
          kInstrumentQuestionDueKey: true,
          'tuner_usage_stats_notice_seen': true,
          'tuner_lever_string_count': 26,
          'tuner_lever_top_index': 37,
        });
        await tester.tap(find.text('Lever Harp'));
        await _settle(tester);
        expect(find.text('26 strings'), findsOneWidget);
        await tester.tap(find.text(save));
        await _settle(tester);
        expect(c.read(tunerProvider).leverStringCount, 26);
        expect(c.read(tunerProvider).leverTopIndex, 37);
      });
    });

    testWidgets('back gesture keeps the lever harp and does not ask again',
        (tester) async {
      final c = await launch(tester);
      await tester.binding.handlePopRoute();
      await _settle(tester);
      expect(find.text(title), findsNothing);
      expect(c.read(tunerProvider).selectedHarp, HarpType.leverHarp);
      expect((await prefs()).containsKey(kInstrumentQuestionDueKey), isFalse);
      expect(sink.last('instrument_question_answered'),
          {'choice': 'dismissed'});
      expect(find.text(note), findsOneWidget);
    });

    testWidgets('waits for the usage stats notice', (tester) async {
      await launch(tester, prefs: {kInstrumentQuestionDueKey: true});
      expect(find.text('Help us make Harpie better'), findsOneWidget);
      expect(find.text(title), findsNothing);
      await tester.tap(find.text('I agree'));
      await _settle(tester);
      expect(find.text(title), findsOneWidget);
    });

    testWidgets('comes after the settings the usage stats notice opened',
        (tester) async {
      await launch(tester, prefs: {kInstrumentQuestionDueKey: true});
      await tester.tap(find.text('Go to Settings'));
      await _settle(tester);
      expect(find.text(title), findsNothing);
      await tester.binding.handlePopRoute();
      await _settle(tester);
      expect(find.text(title), findsOneWidget);
    });

    testWidgets('not asked when the instrument was set in those settings',
        (tester) async {
      final c = await launch(tester, prefs: {kInstrumentQuestionDueKey: true});
      await tester.tap(find.text('Go to Settings'));
      await _settle(tester);
      await c
          .read(tunerProvider.notifier)
          .setSelectedHarp(HarpType.pedalHarp);
      await tester.binding.handlePopRoute();
      await _settle(tester);
      expect(find.text(title), findsNothing);
      expect(c.read(tunerProvider).selectedHarp, HarpType.pedalHarp);
    });

    testWidgets('not asked once answered, nor in an upgrade', (tester) async {
      await launch(tester, prefs: {'tuner_usage_stats_notice_seen': true});
      expect(find.text(title), findsNothing);
      expect(sink.names, isNot(contains('instrument_question_shown')));
    });

    // The whole first launch after an update, as main() runs it: cohort, then
    // theme, then the screen, on the prefs each kind of existing install has.
    // `updated` is what the platform says; null means it can't tell.
    const seen = {'tuner_usage_stats_notice_seen': true};
    for (final (who, saved, updated) in <(String, Map<String, Object>, bool?)>[
      (
        'new on 2.0.0 or 2.0.1, never changed a setting',
        {kInstallCohortKey: 'new', 'theme_id': 'maple', ...seen},
        true,
      ),
      (
        'updated from 1.x to 2.0.0 or 2.0.1',
        {kInstallCohortKey: 'upgrade', 'theme_id': 'linen', ...seen},
        true,
      ),
      ('on 1.5, never changed a setting', {'theme_id': 'maple', ...seen}, null),
      ('on a release before 1.5, changed a setting', {'tuner_a4_hz': 442}, null),
      ('on a release before 1.5, never changed a setting', {}, true),
      ('unknown to the platform, no prefs', {}, null),
    ]) {
      testWidgets('existing user never sees it or its note: $who',
          (tester) async {
        SharedPreferences.setMockInitialValues(saved);
        // The update's first launch, then a later one.
        for (var i = 0; i < 2; i++) {
          final cohort =
              await resolveInstallCohort(isUpgrade: () async => updated);
          await resolveStartupTheme(isUpgrade: () async => updated);
          final now = await prefs();
          expect(now.containsKey(kInstrumentQuestionDueKey), isFalse);
          await launch(
            tester,
            prefs: {for (final k in now.getKeys()) k: now.get(k)!},
            cohort: cohort,
          );
          // The one notice an existing user may still be due.
          final agree = find.text('I agree');
          if (agree.evaluate().isNotEmpty) {
            await tester.tap(agree);
            await _settle(tester);
          }
          expect(find.text(title), findsNothing);
          expect(find.text(note), findsNothing);
          expect(sink.names, isNot(contains('instrument_question_shown')));
          await tester.pumpWidget(const SizedBox());
        }
      });
    }

    test('a new install, by the same steps, is asked', () async {
      SharedPreferences.setMockInitialValues({});
      await resolveInstallCohort(isUpgrade: () async => false);
      await resolveStartupTheme(isUpgrade: () async => false);
      expect((await prefs()).getBool(kInstrumentQuestionDueKey), isTrue);
    });

    // A small phone, in every language, at the normal and at the largest text
    // size the app allows, and with iOS's Bold Text on.
    for (final locale in AppLocalizations.supportedLocales) {
      for (final (scale, bold) in [(1.0, false), (1.3, false), (1.0, true)]) {
        testWidgets(
            'fits a 360×640 phone in $locale at $scale×'
            '${bold ? ', bold' : ''}',
            (tester) async {
          tester.view.physicalSize = const Size(360, 640);
          tester.view.devicePixelRatio = 1;
          tester.platformDispatcher.textScaleFactorTestValue = scale;
          tester.platformDispatcher.accessibilityFeaturesTestValue =
              FakeAccessibilityFeatures(boldText: bold);
          addTearDown(() {
            tester.view.reset();
            tester.platformDispatcher.clearAccessibilityFeaturesTestValue();
            tester.platformDispatcher.clearTextScaleFactorTestValue();
          });
          await launch(tester, locale: locale);
          final l10n =
              AppLocalizations.of(tester.element(find.byType(TunerScreen)))!;
          expect(find.text(l10n.selectYourInstrument), findsOneWidget);

          // With the lever harp's strings open too, every label in full.
          await tester.ensureVisible(find.text(l10n.harpTypeLeverHarp));
          await tester.tap(find.text(l10n.harpTypeLeverHarp));
          await _settle(tester);
          expect(tester.takeException(), isNull);
          for (final label in [
            l10n.settingsLeverStringCountLabel,
            l10n.settingsLeverLowestLabel,
            l10n.settingsLeverHighestLabel,
          ]) {
            final text = tester.renderObject<RenderParagraph>(find.descendant(
                of: find.text(label), matching: find.byType(RichText)));
            expect(text.didExceedMaxLines, isFalse, reason: label);
          }
          // No name on the three narrow tiles is broken inside a word.
          for (final name in [
            l10n.harpTypeLeverHarp,
            l10n.harpTypePedalHarp,
            l10n.instrumentQuestionOther,
          ]) {
            final text = tester.renderObject<RenderParagraph>(find.descendant(
                of: find.text(name), matching: find.byType(RichText)));
            for (final word in name.split(' ')) {
              final painter = TextPainter(
                text: TextSpan(text: word, style: text.text.style),
                textScaler: text.textScaler,
                textDirection: TextDirection.ltr,
              )..layout();
              expect(painter.width, lessThanOrEqualTo(text.constraints.maxWidth),
                  reason: word);
            }
          }
          await tester
              .ensureVisible(find.text(l10n.instrumentQuestionSaveBtn));
          await _settle(tester);
          if (scale == 1.0) {
            // No scrolling needed at the normal text size.
            expect(find.text(l10n.harpTypeLeverHarp).hitTestable(),
                findsOneWidget);
          }
          await tester.ensureVisible(find.text(l10n.harpTypePedalHarp));
          await tester.tap(find.text(l10n.harpTypePedalHarp));
          await _settle(tester);
          await tester
              .ensureVisible(find.text(l10n.instrumentQuestionSaveBtn));
          await tester.tap(find.text(l10n.instrumentQuestionSaveBtn));
          await _settle(tester);
          expect(tester.takeException(), isNull);

          // The note must not cover the key it points at.
          if (scale == 1.0) {
            final key = find.text(l10n.settingsDisplayHarpPedal);
            expect(
                tester
                    .getRect(find.descendant(
                        of: find.byType(SnackBar),
                        matching: find.byType(Material)))
                    .top,
                greaterThanOrEqualTo(tester.getRect(key).bottom));
          }
        });
      }
    }
  });

  // ── Onboarding offer ───────────────────────────────────────────────────────

  group('device layout offer', () {
    setUp(() => LayoutNotifier.offerEnabled = true);

    testWidgets('"Try it" switches to the device layout', (tester) async {
      await tester.pumpWidget(_screen());
      await _settle(tester);
      expect(find.text('Meet the new layout'), findsOneWidget);
      expect(sink.names, contains('layout_offer_shown'));

      await tester.tap(find.text('Try it'));
      await _settle(tester);
      expect(find.text('Meet the new layout'), findsNothing);
      expect(find.byType(DeviceTuner), findsOneWidget);
      expect(sink.last('layout_offer_answered'), {'choice': 'try'});
      expect(sink.last('layout_changed'),
          {'layout': 'device', 'source': 'offer'});

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getBool(LayoutNotifier.kOfferSeenKey), isTrue);
      expect(prefs.getBool(LayoutNotifier.kDeviceLayoutKey), isTrue);
    });

    testWidgets('after "Try it", Switch back returns to classic',
        (tester) async {
      await tester.pumpWidget(_screen());
      await _settle(tester);
      await tester.tap(find.text('Try it'));
      await _settle(tester);
      expect(find.byType(DeviceTuner), findsOneWidget);
      expect(
          find.text('Switched to the new layout. '
              'You can switch back anytime in Settings.'),
          findsOneWidget);

      await tester.tap(find.text('Switch back'));
      await _settle(tester);
      expect(find.byType(TunerGauge), findsOneWidget);
      expect(sink.last('layout_changed'),
          {'layout': 'classic', 'source': 'switch_back'});
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getBool(LayoutNotifier.kDeviceLayoutKey), isFalse);
    });

    testWidgets('the switch-back note goes away on its own', (tester) async {
      await tester.pumpWidget(_screen());
      await _settle(tester);
      await tester.tap(find.text('Try it'));
      await _settle(tester);
      await tester.pump(const Duration(seconds: 9));
      await _settle(tester);
      expect(find.text('Switch back'), findsNothing);
      expect(find.byType(DeviceTuner), findsOneWidget);
    });

    testWidgets('"Maybe later" keeps classic and points to Settings',
        (tester) async {
      await tester.pumpWidget(_screen());
      await _settle(tester);

      // The dialog scrolls on a short screen.
      await tester.ensureVisible(find.text('Maybe later'));
      await tester.tap(find.text('Maybe later'));
      await _settle(tester);
      expect(sink.last('layout_offer_answered'), {'choice': 'not_now'});
      expect(find.byType(TunerGauge), findsOneWidget);
      expect(
          find.text(
              'Changed your mind? Pick the new layout anytime in Settings.'),
          findsOneWidget);
      expect(sink.names, contains('layout_later_shown'));
      expect(sink.names, isNot(contains('layout_changed')));

      // Its button opens Settings on the layout picker.
      await tester.tap(find.descendant(
          of: find.byType(SnackBar), matching: find.text('Settings')));
      await _settle(tester);
      expect(sink.names, contains('layout_later_settings'));
      expect(find.text('Layout'), findsOneWidget);
      expect(find.text('Tuner'), findsOneWidget);
    });

    testWidgets('never shows again once seen', (tester) async {
      await tester.pumpWidget(
          _screen(prefs: {LayoutNotifier.kOfferSeenKey: true}));
      await _settle(tester);
      expect(find.text('Meet the new layout'), findsNothing);
    });
  });

  // ── Notifier ───────────────────────────────────────────────────────────────

  group('tap-to-hear in the notifier', () {
    ProviderContainer container() {
      SharedPreferences.setMockInitialValues({});
      final c = ProviderContainer(
          overrides: [tunerProvider.overrideWith(_ToneTuner.new)]);
      addTearDown(c.dispose);
      return c;
    }

    test('precomputes the user\'s lever layout, not the default one',
        () async {
      final c = container();
      final n = c.read(tunerProvider.notifier) as _ToneTuner;
      await n.setLeverStringCount(40);
      n.precomputeReferenceTones();
      final s = c.read(tunerProvider);
      final want = HarpPresets.stringsFor(HarpType.leverHarp,
              leverStringCount: s.leverStringCount,
              leverTopIndex: s.leverTopIndex)
          .map((x) => x.frequencyAt(s.a4Hz.toDouble()));
      expect(n.player.precomputed, containsAll(want));
      expect(n.player.precomputed.length, 40);
    });

    test('entering reference mode starts with no string pinned', () async {
      final c = container();
      final n = c.read(tunerProvider.notifier);
      final strings = HarpPresets.stringsFor(HarpType.leverHarp);
      // A device-layout tap in auto mode leaves referenceString set.
      n.state = n.state.copyWith(referenceString: strings.first);
      await n.setTunerMode(TunerMode.reference);
      expect(c.read(tunerProvider).referenceString, isNull);

      await n.prepareTapToHear();
      expect(c.read(tunerProvider).tunerMode, TunerMode.auto);
    });
  });
}
