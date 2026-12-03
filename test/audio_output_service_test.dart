import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:harp_tuner/services/audio_output_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('com.harptuner/audio_output');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  void answer(Object? Function(MethodCall) handler) =>
      messenger.setMockMethodCallHandler(channel, (call) async {
        expect(call.method, 'getVolume');
        return handler(call);
      });

  tearDown(() => messenger.setMockMethodCallHandler(channel, null));

  group('AudioOutputService.isMuted', () {
    test('volume 0 is muted', () async {
      answer((_) => 0.0);
      expect(await AudioOutputService().isMuted(), isTrue);
    });

    test('any audible volume is not muted', () async {
      answer((_) => 0.07); // one Android step of 15
      expect(await AudioOutputService().isMuted(), isFalse);
      answer((_) => 1.0);
      expect(await AudioOutputService().isMuted(), isFalse);
    });

    // An unknown volume must never nag: treat it as audible.
    test('null answer is not muted', () async {
      answer((_) => null);
      expect(await AudioOutputService().isMuted(), isFalse);
    });

    test('platform error is swallowed and not muted', () async {
      answer((_) => throw PlatformException(code: 'boom'));
      expect(await AudioOutputService().isMuted(), isFalse);
    });

    test('missing native handler (old build, tests) is not muted', () async {
      expect(await AudioOutputService().isMuted(), isFalse);
    });
  });
}
