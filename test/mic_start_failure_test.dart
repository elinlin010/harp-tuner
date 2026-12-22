import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:harp_tuner/services/pitch_detection_service.dart';
import 'package:mic_stream/mic_stream.dart';

/// The mic can't start (a call or another app holds it): the plugin reports
/// the failure on its event channel. The app shows an alert for it, so it must
/// reach the listener and nothing else. In 2.0.0 a copy also escaped as an
/// uncaught error, which Crashlytics logged as a fatal crash.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const events = EventChannel('aaron.code.com/mic_stream');
  const methods = MethodChannel('aaron.code.com/mic_stream_method_channel');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  late bool micBusy;

  setUp(() {
    MicStream.shouldRequestPermission(false);
    micBusy = true;
    messenger.setMockStreamHandler(
      events,
      MockStreamHandler.inline(onListen: (_, sink) {
        if (micBusy) {
          sink.error(
            code: '-3',
            message: 'Error encountered starting audio capture, '
                'see details for more information.',
            details: 'Session activation failed',
          );
        } else {
          sink.success(Uint8List(8));
        }
      }),
    );
    messenger.setMockMethodCallHandler(
        methods, (call) async => call.method == 'getSampleRate' ? 48000.0 : null);
  });

  tearDown(() {
    messenger.setMockStreamHandler(events, null);
    messenger.setMockMethodCallHandler(methods, null);
  });

  /// Starts the service, lets it run briefly, and returns what its listener
  /// got and what escaped uncaught.
  Future<({List<Object> delivered, List<Object> uncaught})> run() async {
    final delivered = <Object>[];
    final uncaught = <Object>[];
    final done = Completer<void>();
    runZonedGuarded(() async {
      final service = PitchDetectionService();
      final sub = service.start().listen((_) {}, onError: delivered.add);
      await Future<void>.delayed(const Duration(milliseconds: 50));
      await sub.cancel();
      service.dispose();
      await Future<void>.delayed(const Duration(milliseconds: 20));
      done.complete();
    }, (e, _) => uncaught.add(e));
    await done.future;
    return (delivered: delivered, uncaught: uncaught);
  }

  test('a mic that cannot start is reported once and never goes uncaught',
      () async {
    final result = await run();

    expect(result.delivered, hasLength(1));
    expect((result.delivered.single as PitchServiceError).kind,
        MicErrorKind.busy);
    expect(result.uncaught, isEmpty);
  });

  test('Try Again works once the mic is free, with its real sample rate',
      () async {
    await run();
    micBusy = false;

    final result = await run();

    expect(result.delivered, isEmpty);
    expect(result.uncaught, isEmpty);
    expect(await MicStream.sampleRate.timeout(const Duration(seconds: 1)),
        48000);
  });
}
