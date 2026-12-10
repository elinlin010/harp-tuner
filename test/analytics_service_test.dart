import 'package:flutter_test/flutter_test.dart';
import 'package:harp_tuner/services/analytics_service.dart';

class _RecordingSink implements AnalyticsSink {
  final events = <String>[];
  final props = <String, String?>{};
  bool? enabled;

  @override
  Future<void> logEvent(String name, Map<String, Object> params) async =>
      events.add(name);

  @override
  Future<void> setUserProperty(String name, String? value) async =>
      props[name] = value;

  @override
  Future<void> setCollectionEnabled(bool e) async => enabled = e;
}

void main() {
  final analytics = AnalyticsService.instance;
  late _RecordingSink sink;

  setUp(() {
    sink = _RecordingSink();
    analytics.sinkForTest = sink;
  });

  tearDown(() {
    analytics.sinkForTest = null;
    analytics.testDeviceDetectorForTest = null;
  });

  group('Google test devices (pre-launch report, Test Lab)', () {
    test('collection goes off and nothing is logged', () async {
      analytics.testDeviceDetectorForTest = () async => true;
      await analytics.excludeTestDevice();

      expect(analytics.isTestDevice, isTrue);
      expect(sink.enabled, isFalse);
      await analytics.log('tuning_start');
      await analytics.setUserProperty('theme', 'maple');
      expect(sink.events, isEmpty);
      expect(sink.props, isEmpty);
    });

    test('the usage stats setting cannot turn it back on', () async {
      analytics.testDeviceDetectorForTest = () async => true;
      await analytics.excludeTestDevice();

      await analytics.setEnabled(true);
      expect(sink.enabled, isFalse);
      // The user's own choice is still what the setting shows.
      expect(analytics.isEnabled, isTrue);
    });

    test('turning stats off records no opt-out', () async {
      final optOuts = <Map<String, Object>>[];
      analytics.optOutWriterForTest = (r) async => optOuts.add(r);
      analytics.testDeviceDetectorForTest = () async => true;
      await analytics.excludeTestDevice();

      await analytics.recordOptOut(UsageStatsOffSource.settings);
      expect(optOuts, isEmpty);
      analytics.optOutWriterForTest = null;
    });

    test('a setEnabled during the check waits for its answer', () async {
      analytics.testDeviceDetectorForTest =
          () => Future.delayed(const Duration(milliseconds: 10), () => true);
      final check = analytics.excludeTestDevice();
      await analytics.setEnabled(true);
      await check;
      expect(sink.enabled, isFalse);
    });
  });

  test('a real device keeps collecting', () async {
    analytics.testDeviceDetectorForTest = () async => false;
    await analytics.excludeTestDevice();

    expect(analytics.isTestDevice, isFalse);
    expect(sink.enabled, isNull); // left as the user set it
    await analytics.log('tuning_start');
    expect(sink.events, ['tuning_start']);
    await analytics.setEnabled(false);
    expect(sink.enabled, isFalse);
    await analytics.setEnabled(true);
    expect(sink.enabled, isTrue);
  });
}
