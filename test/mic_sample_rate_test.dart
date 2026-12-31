import 'dart:math';
import 'dart:typed_data';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:harp_tuner/services/pitch_detection_service.dart';
import 'package:mic_stream/mic_stream.dart';

/// The mic's sample rate isn't fixed: iOS can switch between 44.1 and 48 kHz
/// when the audio route changes. The first rate used to be kept until the app
/// was closed, so after a change every note read 1.5 semitones off.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const events = EventChannel('aaron.code.com/mic_stream');
  const methods = MethodChannel('aaron.code.com/mic_stream_method_channel');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  MockStreamHandlerEventSink? mic;
  late double deviceRate;

  /// What the iOS plugin does when a buffer has a new rate.
  Future<void> setDeviceRate(double rate) async {
    deviceRate = rate;
    await messenger.handlePlatformMessage(
      methods.name,
      methods.codec.encodeMethodCall(MethodCall('sampleRateChanged', rate)),
      (_) {},
    );
  }

  setUp(() {
    MicStream.shouldRequestPermission(false);
    deviceRate = 44100;
    messenger.setMockStreamHandler(
      events,
      MockStreamHandler.inline(onListen: (_, sink) => mic = sink),
    );
    messenger.setMockMethodCallHandler(methods,
        (call) async => call.method == 'getSampleRate' ? deviceRate : null);
  });

  tearDown(() {
    messenger.setMockStreamHandler(events, null);
    messenger.setMockMethodCallHandler(methods, null);
  });

  /// The next [samples] of a held A4, as a mic at the device's rate records it.
  var phase = 0.0;
  Uint8List a4(int samples) {
    final pcm = Int16List(samples);
    for (var i = 0; i < samples; i++) {
      pcm[i] = (12000 * sin(phase)).round();
      phase += 2 * pi * 440 / deviceRate;
    }
    return pcm.buffer.asUint8List();
  }

  Future<void> settle() =>
      Future<void>.delayed(const Duration(milliseconds: 600));

  void expectA4(List<PitchResult> heard) {
    expect(heard, isNotEmpty);
    expect(heard.map((r) => r.frequency), everyElement(closeTo(440, 2)));
  }

  test('a rate change while listening is followed', () async {
    final service = PitchDetectionService();
    addTearDown(service.dispose);
    final heard = <PitchResult>[];
    service.start().listen((r) => heard.add(r!));
    await settle();

    await setDeviceRate(44100);
    // Half of this window stays behind for the next one (50% overlap). It must
    // not end up in a window with samples of the new rate.
    mic!.success(a4(4096));
    await settle();
    expectA4(heard);

    heard.clear();
    await setDeviceRate(48000);
    for (var i = 0; i < 2; i++) {
      mic!.success(a4(4096));
      await settle();
    }
    expect(heard, hasLength(2));
    expectA4(heard);
  });

  test('a rate change between two sessions is followed', () async {
    final service = PitchDetectionService();
    addTearDown(service.dispose);
    service.start().listen((_) {});
    await settle();
    await setDeviceRate(44100);
    mic!.success(a4(4096));
    await settle();
    service.stop();

    final heard = <PitchResult>[];
    service.start().listen((r) => heard.add(r!));
    await settle();
    await setDeviceRate(48000);
    mic!.success(a4(4096));
    await settle();
    expectA4(heard);
    expect(await MicStream.sampleRate, 48000);

    // A third session starts at the last known rate, without a new report.
    service.stop();
    heard.clear();
    service.start().listen((r) => heard.add(r!));
    await settle();
    mic!.success(a4(4096));
    await settle();
    expectA4(heard);
  });
}
