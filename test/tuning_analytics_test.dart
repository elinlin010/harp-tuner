import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:harp_tuner/models/harp_type.dart';
import 'package:harp_tuner/providers/tuner_provider.dart';
import 'package:harp_tuner/services/analytics_service.dart';
import 'package:harp_tuner/services/tuning_analytics.dart';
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

void main() {
  late _RecordingSink sink;
  late DateTime now;
  late TuningAnalytics tracker;

  const idle = TunerState(selectedHarp: HarpType.leverHarp);
  const listening = TunerState(selectedHarp: HarpType.leverHarp, isListening: true);

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    sink = _RecordingSink();
    AnalyticsService.instance.sinkForTest = sink;
    now = DateTime(2026, 11, 30, 12);
    tracker = TuningAnalytics(clock: () => now);
  });

  tearDown(() => AnalyticsService.instance.sinkForTest = null);

  Future<void> settle() => Future<void>.delayed(Duration.zero);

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
    });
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
}
