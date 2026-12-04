import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:harp_tuner/data/harp_presets.dart';
import 'package:harp_tuner/l10n/app_localizations.dart';
import 'package:harp_tuner/models/harp_type.dart';
import 'package:harp_tuner/providers/layout_provider.dart';
import 'package:harp_tuner/providers/tuner_provider.dart';
import 'package:harp_tuner/screens/tuner_screen.dart';
import 'package:harp_tuner/services/analytics_service.dart';
import 'package:harp_tuner/theme/app_theme.dart';
import 'package:harp_tuner/theme/device_finish.dart';
import 'package:harp_tuner/theme/theme_provider.dart';
import 'package:harp_tuner/widgets/device_tuner.dart';
import 'package:harp_tuner/widgets/string_visualizer.dart';
import 'package:harp_tuner/widgets/tuner_gauge.dart';
import 'package:shared_preferences/shared_preferences.dart';

// ignore_for_file: invalid_use_of_visible_for_testing_member

class _RecordingSink implements AnalyticsSink {
  final events = <(String, Map<String, Object>)>[];
  final props = <String, String?>{};

  @override
  Future<void> logEvent(String name, Map<String, Object> params) async =>
      events.add((name, params));

  @override
  Future<void> setUserProperty(String name, String? value) async =>
      props[name] = value;

  @override
  Future<void> setCollectionEnabled(bool e) async {}

  List<String> get names => events.map((e) => e.$1).toList();
  Map<String, Object> last(String name) =>
      events.lastWhere((e) => e.$1 == name).$2;
}

/// A tuner that never touches the mic: records key presses instead.
class _StubTuner extends TunerNotifier {
  int listenToggles = 0;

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
}

Widget _screen({
  Map<String, Object> prefs = const {},
  _StubTuner? tuner,
  TunerThemeData? theme,
}) {
  SharedPreferences.setMockInitialValues(prefs);
  return ProviderScope(
    overrides: [
      tunerProvider.overrideWith(() => tuner ?? _StubTuner()),
      if (theme != null) startupThemeProvider.overrideWithValue(theme),
    ],
    child: const MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      locale: Locale('en'),
      home: TunerScreen(),
    ),
  );
}

Widget _device(TunerThemeData theme, {double? cents, HarpType? harp}) {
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
        detectedHz: cents == null ? null : 415.8,
        isListening: cents != null,
        isStale: false,
        mode: TunerMode.auto,
        harp: harp,
        leverStringCount: 34,
        a4Hz: 440,
        strings: strings,
        activeString: null,
        theme: theme,
      ),
    ),
  );
}

// The screen's listen button pulses forever, so pumpAndSettle never settles.
Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 6; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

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

    test('setLayout saves and logs layout_changed', () async {
      final c = await launch({});
      await c.read(layoutProvider.notifier).toggleDeviceLayout();
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getBool(LayoutNotifier.kDeviceLayoutKey), isTrue);
      expect(sink.last('layout_changed'),
          {'layout': 'device', 'source': 'settings'});
      expect(sink.props['layout'], 'device');
    });
  });

  // ── Device widget ──────────────────────────────────────────────────────────

  group('DeviceTuner renders', () {
    for (final theme in TunerThemes.all) {
      testWidgets(theme.id, (tester) async {
        for (final cents in [2.0, -30.0, 30.0, null]) {
          await tester.pumpWidget(
              _device(theme, cents: cents, harp: HarpType.leverHarp));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull,
              reason: '${theme.id} cents=$cents');
        }
        await tester.pumpWidget(_device(theme, cents: 2));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: '${theme.id} no harp');
      });
    }

    testWidgets('no instrument: no string rail, no reference key',
        (tester) async {
      await tester.pumpWidget(_device(TunerThemes.linen, cents: 2));
      await tester.pumpAndSettle();
      expect(find.byType(StringVisualizer), findsNothing);
      expect(find.byIcon(Icons.volume_up_rounded), findsNothing);
      expect(find.text('CHROMATIC'), findsOneWidget);
    });

    testWidgets('lever harp: rail and both keys', (tester) async {
      await tester.pumpWidget(
          _device(TunerThemes.maple, cents: 2, harp: HarpType.leverHarp));
      await tester.pumpAndSettle();
      expect(find.byType(StringVisualizer), findsOneWidget);
      expect(find.byIcon(Icons.volume_up_rounded), findsOneWidget);
      expect(find.text('LEVER 34'), findsOneWidget);
      expect(find.text('415.8 Hz'), findsOneWidget);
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

    testWidgets('keys start listening and switch to reference mode',
        (tester) async {
      final tuner = _StubTuner();
      await tester.pumpWidget(_screen(
          prefs: {LayoutNotifier.kDeviceLayoutKey: true}, tuner: tuner));
      await _settle(tester);

      await tester.tap(find.byIcon(Icons.mic_none_rounded));
      await _settle(tester);
      expect(tuner.listenToggles, 1);
      expect(find.byIcon(Icons.mic_rounded), findsOneWidget);

      await tester.tap(find.byIcon(Icons.volume_up_rounded));
      await _settle(tester);
      expect(tuner.state.tunerMode, TunerMode.reference);
      await tester.tap(find.byIcon(Icons.volume_up_rounded));
      await _settle(tester);
      expect(tuner.state.tunerMode, TunerMode.auto);
    });

    testWidgets('settings switch turns the device layout on and off',
        (tester) async {
      await tester.pumpWidget(_screen());
      await _settle(tester);
      expect(find.byType(TunerGauge), findsOneWidget);

      await tester.tap(find.text('Settings'));
      await _settle(tester);
      final row = find.text('Device layout');
      await tester.scrollUntilVisible(row, 200,
          scrollable: find.byType(Scrollable).last);
      await tester.tap(row);
      await _settle(tester);
      expect(sink.last('layout_changed'),
          {'layout': 'device', 'source': 'settings'});

      Navigator.of(tester.element(row)).pop();
      await _settle(tester);
      expect(find.byType(DeviceTuner), findsOneWidget);

      // The knob opens settings in the device layout.
      await tester.tap(find.byIcon(Icons.settings_rounded));
      await _settle(tester);
      await tester.scrollUntilVisible(row, 200,
          scrollable: find.byType(Scrollable).last);
      await tester.tap(row);
      await _settle(tester);
      expect(sink.last('layout_changed'),
          {'layout': 'classic', 'source': 'settings'});
    });
  });

  // ── Onboarding offer ───────────────────────────────────────────────────────

  group('device layout offer', () {
    setUp(() => LayoutNotifier.offerEnabled = true);

    testWidgets('"Try it" switches to the device layout', (tester) async {
      await tester.pumpWidget(_screen());
      await _settle(tester);
      expect(find.text('Try the new layout?'), findsOneWidget);
      expect(sink.names, contains('layout_offer_shown'));

      await tester.tap(find.text('Try it'));
      await _settle(tester);
      expect(find.text('Try the new layout?'), findsNothing);
      expect(find.byType(DeviceTuner), findsOneWidget);
      expect(sink.last('layout_offer_answered'), {'choice': 'try'});
      expect(sink.last('layout_changed'),
          {'layout': 'device', 'source': 'offer'});

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getBool(LayoutNotifier.kOfferSeenKey), isTrue);
      expect(prefs.getBool(LayoutNotifier.kDeviceLayoutKey), isTrue);
    });

    testWidgets('"Not now" keeps classic and says where the switch is',
        (tester) async {
      await tester.pumpWidget(_screen());
      await _settle(tester);

      await tester.tap(find.text('Not now'));
      await _settle(tester);
      expect(sink.last('layout_offer_answered'), {'choice': 'not_now'});
      expect(find.text('Try it anytime'), findsOneWidget);
      expect(
        find.text('You can switch to the new layout anytime in '
            'Settings › Theme › Device layout.'),
        findsOneWidget,
      );
      expect(sink.names, contains('layout_later_shown'));

      await tester.tap(find.text('Got it'));
      await _settle(tester);
      expect(find.text('Try it anytime'), findsNothing);
      expect(find.byType(TunerGauge), findsOneWidget);
      expect(sink.names, contains('layout_later_closed'));
      expect(sink.names, isNot(contains('layout_changed')));
    });

    testWidgets('never shows again once seen', (tester) async {
      await tester.pumpWidget(
          _screen(prefs: {LayoutNotifier.kOfferSeenKey: true}));
      await _settle(tester);
      expect(find.text('Try the new layout?'), findsNothing);
    });
  });

  // Release 1.5.3 ships with the device layout and the hardware themes
  // hidden (flutter_test_config turns them on for the tests above).
  group('1.5.3: device layout and hardware themes hidden', () {
    setUp(() {
      LayoutNotifier.deviceLayoutEnabled = false;
      TunerThemes.hardwareThemesEnabled = false;
      LayoutNotifier.offerEnabled = true;
    });
    tearDown(() {
      LayoutNotifier.deviceLayoutEnabled = true;
      TunerThemes.hardwareThemesEnabled = true;
    });

    test('the picker offers no Cobalt or Charcoal', () {
      final ids = TunerThemes.offered.map((t) => t.id);
      expect(ids, isNot(contains('cobalt')));
      expect(ids, isNot(contains('charcoal')));
      expect(ids, hasLength(8));
    });

    testWidgets('no offer, no switch, classic even if device was saved',
        (tester) async {
      await tester.pumpWidget(_screen(prefs: {'ui_device_layout': true}));
      await _settle(tester);
      expect(find.text('Try the new layout?'), findsNothing);
      expect(find.byType(DeviceTuner), findsNothing);
      expect(find.byType(TunerGauge), findsOneWidget);

      await tester.tap(find.text('Settings'));
      await _settle(tester);
      await tester.scrollUntilVisible(find.text('Dark mode'), 200,
          scrollable: find.byType(Scrollable).last);
      expect(find.text('Device layout'), findsNothing);
      expect(find.text('Cobalt'), findsNothing);
    });
  });
}
