import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:harp_tuner/l10n/app_localizations.dart';
import 'package:harp_tuner/models/harp_type.dart';
import 'package:harp_tuner/providers/tuner_provider.dart';
import 'package:harp_tuner/screens/tuner_screen.dart';
import 'package:harp_tuner/services/analytics_service.dart';
import 'package:harp_tuner/services/feedback_service.dart';
import 'package:harp_tuner/services/tuning_analytics.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _RecordingSink implements AnalyticsSink {
  final events = <(String, Map<String, Object>)>[];
  final props = <String, String?>{};
  bool? enabled;

  @override
  Future<void> logEvent(String name, Map<String, Object> params) async =>
      events.add((name, params));

  @override
  Future<void> setUserProperty(String name, String? value) async =>
      props[name] = value;

  @override
  Future<void> setCollectionEnabled(bool e) async => enabled = e;

  List<String> get names => events.map((e) => e.$1).toList();
  Map<String, Object> last(String name) =>
      events.lastWhere((e) => e.$1 == name).$2;
}

// ignore_for_file: invalid_use_of_visible_for_testing_member

void main() {
  late _RecordingSink sink;
  late List<Map<String, Object>> optOuts;
  late DateTime now;
  late TuningAnalytics tracker;

  const idle = TunerState(selectedHarp: HarpType.leverHarp);
  const listening = TunerState(selectedHarp: HarpType.leverHarp, isListening: true);

  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    PackageInfo.setMockInitialValues(
      appName: 'Harpie',
      packageName: 'com.career010.harpie',
      version: '1.5.2',
      buildNumber: '36',
      buildSignature: '',
    );
    sink = _RecordingSink();
    AnalyticsService.instance.sinkForTest = sink;
    optOuts = [];
    AnalyticsService.instance.optOutWriterForTest = (r) async => optOuts.add(r);
    now = DateTime(2026, 11, 30, 12);
    tracker = TuningAnalytics(clock: () => now);
  });

  tearDown(() {
    AnalyticsService.instance.sinkForTest = null;
    AnalyticsService.instance.optOutWriterForTest = null;
    FeedbackService.instance.availableForTest = false;
  });

  Future<ProviderContainer> launch() async {
    final c = ProviderContainer();
    addTearDown(c.dispose);
    c.read(tunerProvider);
    await Future<void>.delayed(const Duration(milliseconds: 20));
    return c;
  }

  Future<void> settle() => Future<void>.delayed(Duration.zero);
  // recordOptOut looks up the app version (a platform call) before writing.
  Future<void> recorded() =>
      Future<void>.delayed(const Duration(milliseconds: 50));
  // The tuner screen's mic button pulses forever, so pumpAndSettle can't.
  Future<void> ui(WidgetTester t) async {
    for (var i = 0; i < 10; i++) {
      await t.pump(const Duration(milliseconds: 100));
    }
  }

  test('a session that reaches in-tune logs in_tune and the milestones', () async {
    tracker.observe(idle, listening);
    // G3 at +4 cents, then A3 at -10 cents: two strings in tune.
    tracker.observe(listening, listening.copyWith(detectedHz: 196.45, cents: 4));
    await settle();
    tracker.observe(listening, listening.copyWith(detectedHz: 218.7, cents: -10));
    now = now.add(const Duration(seconds: 42));
    tracker.observe(listening.copyWith(detectedHz: 218.7, cents: -10), idle);
    await settle();

    expect(sink.names, containsAll(['tuning_start', 'first_pitch', 'first_in_tune', 'tuning_end']));
    expect(sink.last('tuning_end'), {
      'mode': 'auto',
      'harp': 'lever',
      'outcome': 'in_tune',
      'duration_s': 42,
      'strings_in_tune': 2,
      'mode_switches': 0,
    });
    expect(sink.last('tuning_mode'),
        {'mode': 'auto', 'harp': 'lever', 'outcome': 'in_tune', 'duration_s': 42});
  });

  test('outcomes: heard, silent, short', () async {
    // Pitch outside ±15 cents only.
    tracker.observe(idle, listening);
    tracker.observe(listening, listening.copyWith(detectedHz: 200, cents: 30));
    now = now.add(const Duration(seconds: 20));
    tracker.observe(listening, idle);
    expect(sink.last('tuning_end')['outcome'], 'heard');

    // Stale readings never count as in tune.
    tracker.observe(idle, listening);
    tracker.observe(listening, listening.copyWith(detectedHz: 196, cents: 1, isStale: true));
    tracker.observe(listening, idle);
    expect(sink.last('tuning_end')['outcome'], 'heard');

    tracker.observe(idle, listening);
    now = now.add(const Duration(seconds: 10));
    tracker.observe(listening, idle);
    expect(sink.last('tuning_end')['outcome'], 'silent');

    tracker.observe(idle, listening);
    now = now.add(const Duration(seconds: 1));
    tracker.observe(listening, idle);
    expect(sink.last('tuning_end')['outcome'], 'short');
  });

  test('switching mode mid-session reports mixed', () {
    tracker.observe(idle, listening);
    tracker.observe(listening, listening.copyWith(tunerMode: TunerMode.reference));
    tracker.observe(listening.copyWith(tunerMode: TunerMode.reference), idle);
    expect(sink.last('tuning_end')['mode'], 'mixed');
  });

  test('each mode used gets its own tuning_mode, with its own time and outcome', () {
    final ref = listening.copyWith(tunerMode: TunerMode.reference);
    // 20 s auto (heard, not in tune) → 30 s reference (in tune) → 5 s auto.
    tracker.observe(idle, listening);
    tracker.observe(listening, listening.copyWith(detectedHz: 200, cents: 30));
    now = now.add(const Duration(seconds: 20));
    tracker.observe(listening, ref);
    tracker.observe(ref, ref.copyWith(detectedHz: 196, cents: 2));
    now = now.add(const Duration(seconds: 30));
    tracker.observe(ref, listening);
    now = now.add(const Duration(seconds: 5));
    tracker.observe(listening, idle);

    final switches = sink.events.where((e) => e.$1 == 'mode_switch').map((e) => e.$2['to']);
    expect(switches, ['reference', 'auto']);
    final modes = sink.events.where((e) => e.$1 == 'tuning_mode').map((e) => e.$2).toList();
    expect(modes, [
      {'mode': 'auto', 'harp': 'lever', 'outcome': 'heard', 'duration_s': 25},
      {'mode': 'reference', 'harp': 'lever', 'outcome': 'in_tune', 'duration_s': 30},
    ]);
    expect(sink.last('tuning_end')['mode_switches'], 2);
    expect(sink.last('tuning_end')['duration_s'], 55);
  });

  test('a reference-only session sends one reference tuning_mode', () {
    final ref = listening.copyWith(tunerMode: TunerMode.reference);
    tracker.observe(idle.copyWith(tunerMode: TunerMode.reference), ref);
    now = now.add(const Duration(seconds: 8));
    tracker.observe(ref, idle.copyWith(tunerMode: TunerMode.reference));
    final modes = sink.events.where((e) => e.$1 == 'tuning_mode').map((e) => e.$2['mode']);
    expect(modes, ['reference']);
    expect(sink.names, isNot(contains('mode_switch')));
    expect(sink.last('tuning_mode')['outcome'], 'silent');
  });

  test('leaving the app ends the session; coming back listening starts one', () {
    tracker.observe(idle, listening.copyWith(tunerMode: TunerMode.reference));
    final ref = listening.copyWith(tunerMode: TunerMode.reference);
    now = now.add(const Duration(seconds: 30));
    tracker.suspend();
    expect(sink.names.where((n) => n == 'tuning_end'), hasLength(1));
    expect(sink.last('tuning_end')['mode'], 'reference');
    expect(sink.last('tuning_end')['duration_s'], 30);

    // Background time is not counted; a second suspend logs nothing.
    now = now.add(const Duration(minutes: 10));
    tracker.suspend();
    tracker.resume(ref);
    expect(sink.names.where((n) => n == 'tuning_start'), hasLength(2));
    tracker.resume(ref); // already running: no second start
    expect(sink.names.where((n) => n == 'tuning_start'), hasLength(2));
    now = now.add(const Duration(seconds: 5));
    tracker.observe(ref, idle);
    expect(sink.names.where((n) => n == 'tuning_end'), hasLength(2));
    expect(sink.last('tuning_end')['duration_s'], 5);

    // Coming back while not listening starts nothing.
    tracker.resume(idle);
    expect(sink.names.where((n) => n == 'tuning_start'), hasLength(2));
  });

  test('milestones are logged once per install', () async {
    for (var i = 0; i < 2; i++) {
      tracker.observe(idle, listening);
      tracker.observe(listening, listening.copyWith(detectedHz: 196, cents: 0));
      await settle();
      tracker.observe(listening, idle);
    }
    expect(sink.names.where((n) => n == 'first_in_tune'), hasLength(1));
    expect(sink.names.where((n) => n == 'tuning_end'), hasLength(2));
  });

  test('mic denial, reference tones and the harp user property', () {
    tracker.observe(idle, idle.copyWith(permissionDenied: true));
    tracker.observe(idle, idle.copyWith(isPlayingTone: true));
    tracker.observe(idle, const TunerState(selectedHarp: HarpType.pedalHarp));
    expect(sink.names, containsAll(['mic_denied', 'reference_tone']));
    expect(sink.last('reference_tone'), {'harp': 'lever'});
    expect(sink.props['harp'], 'pedal');
    expect(sink.props['lever_strings'], isNull);
  });

  test('opting out stops events and tells the SDK', () async {
    await AnalyticsService.instance.setEnabled(false);
    tracker.observe(idle, listening);
    tracker.observe(listening, idle);
    expect(sink.enabled, isFalse);
    expect(sink.events, isEmpty);
    await AnalyticsService.instance.setEnabled(true);
  });

  test('without Firebase every call is a no-op', () async {
    AnalyticsService.instance.sinkForTest = null;
    expect(AnalyticsService.instance.isAvailable, isFalse);
    await AnalyticsService.instance.log('tuning_start');
    await AnalyticsService.instance.logOnce('first_in_tune');
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getKeys(), isEmpty);
  });

  test('toggleShareUsageStats saves the choice and applies it on load', () async {
    final c = ProviderContainer();
    addTearDown(c.dispose);
    c.read(tunerProvider);
    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect(c.read(tunerProvider).shareUsageStats, isTrue);

    await c.read(tunerProvider.notifier).toggleShareUsageStats();
    expect(c.read(tunerProvider).shareUsageStats, isFalse);
    expect(sink.enabled, isFalse);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool('tuner_share_usage_stats'), isFalse);

    // A fresh launch reads it back and re-applies it to the SDK.
    sink.enabled = null;
    final c2 = ProviderContainer();
    addTearDown(c2.dispose);
    c2.read(tunerProvider);
    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect(c2.read(tunerProvider).shareUsageStats, isFalse);
    expect(sink.enabled, isFalse);
    await AnalyticsService.instance.setEnabled(true);
  });

  group('first-launch usage stats notice', () {
    test('is due once, on a fresh or updated install', () async {
      final c = await launch();
      expect(c.read(tunerProvider).usageStatsNoticeDue, isTrue);

      await c.read(tunerProvider.notifier).markUsageStatsNoticeSeen();
      expect(c.read(tunerProvider).usageStatsNoticeDue, isFalse);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getBool('tuner_usage_stats_notice_seen'), isTrue);

      final c2 = await launch();
      expect(c2.read(tunerProvider).usageStatsNoticeDue, isFalse);
    });

    test('is not due when stats are already off', () async {
      SharedPreferences.setMockInitialValues({'tuner_share_usage_stats': false});
      final c = await launch();
      expect(c.read(tunerProvider).usageStatsNoticeDue, isFalse);
      await AnalyticsService.instance.setEnabled(true);
    });

    test('is not due in a build without Firebase', () async {
      AnalyticsService.instance.sinkForTest = null;
      final c = await launch();
      expect(c.read(tunerProvider).usageStatsNoticeDue, isFalse);
    });
  });

  group('opt-out record', () {
    test('turning stats off sends one record with its source; on sends none',
        () async {
      final c = await launch();
      final n = c.read(tunerProvider.notifier);
      await n.toggleShareUsageStats(source: UsageStatsOffSource.notice);
      await recorded();
      expect(optOuts, hasLength(1));
      expect(optOuts.single['source'], 'notice');
      expect(optOuts.single.keys.toSet(), {'source', 'platform', 'appVersion'});
      expect(optOuts.single['appVersion'], '1.5.2+36');

      await n.toggleShareUsageStats(); // back on
      await recorded();
      expect(optOuts, hasLength(1));

      await n.toggleShareUsageStats(); // off from settings
      await recorded();
      expect(optOuts.last['source'], 'settings');
      await AnalyticsService.instance.setEnabled(true);
    });

    test('a failing write never reaches the caller', () async {
      AnalyticsService.instance.optOutWriterForTest =
          (_) async => throw StateError('offline');
      final c = await launch();
      await c.read(tunerProvider.notifier).toggleShareUsageStats();
      await recorded();
      expect(c.read(tunerProvider).shareUsageStats, isFalse);
      await AnalyticsService.instance.setEnabled(true);
    });
  });

  testWidgets('notice: Go to Settings opens the switch; turning it off there '
      'records source notice; the notice never shows again', (tester) async {
    FeedbackService.instance.availableForTest = true;
    Widget app() => const ProviderScope(
          child: MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            locale: Locale('en'),
            home: TunerScreen(),
          ),
        );
    await tester.pumpWidget(app());
    await ui(tester);

    expect(find.text('Help us make Harpie better'), findsOneWidget);
    await tester.tap(find.text('Go to Settings'));
    await ui(tester);

    expect(find.text('Help us make Harpie better'), findsNothing);
    final row = find.text('Share anonymous usage stats');
    expect(row, findsOneWidget);
    await tester.tap(row);
    await ui(tester);
    await ui(tester);
    expect(optOuts.single['source'], 'notice');

    // Next launch: no notice.
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(app());
    await ui(tester);
    expect(find.text('Help us make Harpie better'), findsNothing);
    await AnalyticsService.instance.setEnabled(true);
  });

  testWidgets('notice: the main button closes it and leaves stats on', (tester) async {
    await tester.pumpWidget(const ProviderScope(
      child: MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: Locale('en'),
        home: TunerScreen(),
      ),
    ));
    await ui(tester);
    await tester.tap(find.text('I agree'));
    await ui(tester);
    expect(find.text('Help us make Harpie better'), findsNothing);
    expect(sink.enabled, isNull);
    expect(optOuts, isEmpty);
  });
}
