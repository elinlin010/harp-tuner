import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:harp_tuner/l10n/app_localizations.dart';
import 'package:harp_tuner/providers/tuner_provider.dart';
import 'package:harp_tuner/screens/tuner_screen.dart';
import 'package:harp_tuner/widgets/notice_dialog.dart';
import 'package:mic_stream/mic_stream.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The mic alert from the tap on Start down to the platform channels: the real
/// screen, notifier and pitch service, with only the phone's own answers
/// (permission, microphone) faked.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const micEvents = EventChannel('aaron.code.com/mic_stream');
  const micMethods = MethodChannel('aaron.code.com/mic_stream_method_channel');
  const permissions = MethodChannel('flutter.baseflow.com/permissions/methods');
  // permission_handler's PermissionStatus values and its microphone id.
  const denied = 0, granted = 1, permanentlyDenied = 4, microphone = 7;
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  late bool micBusy;
  late int permission;
  late int micStarts;
  late MockStreamHandlerEventSink mic;
  late List<String> permissionCalls;

  setUp(() {
    MicStream.shouldRequestPermission(false);
    // Without the tuning reminder, which would cover the Stop button on the
    // short test screen.
    SharedPreferences.setMockInitialValues(
        {'tuner_show_tuning_reminder': false});
    micBusy = false;
    permission = granted;
    micStarts = 0;
    permissionCalls = [];
    messenger.setMockMethodCallHandler(micMethods,
        (call) async => call.method == 'getSampleRate' ? 48000.0 : null);
    messenger.setMockMethodCallHandler(permissions, (call) async {
      permissionCalls.add(call.method);
      return switch (call.method) {
        'checkPermissionStatus' => permission,
        'requestPermissions' => {microphone: permission},
        _ => true,
      };
    });
  });

  tearDown(() {
    messenger.setMockStreamHandler(micEvents, null);
    messenger.setMockMethodCallHandler(micMethods, null);
    messenger.setMockMethodCallHandler(permissions, null);
  });

  // Lets the platform answers arrive and the alert finish opening or closing
  // (the Start button pulses forever, so pumpAndSettle can't).
  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  // Opens the tuner and returns a reader for its state.
  Future<TunerState Function()> open(WidgetTester tester) async {
    // Set here, not in setUp: its events only reach the app within the test
    // when it is created inside the test's own clock.
    messenger.setMockStreamHandler(
      micEvents,
      MockStreamHandler.inline(onListen: (_, sink) {
        micStarts++;
        mic = sink;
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
    await tester.pumpWidget(const ProviderScope(
      child: MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: Locale('en'),
        home: TunerScreen(),
      ),
    ));
    await settle(tester);
    final container =
        ProviderScope.containerOf(tester.element(find.byType(TunerScreen)));
    return () => container.read(tunerProvider);
  }

  testWidgets('a busy mic shows one alert per try, and Try Again starts the '
      'tuner once the mic is free', (tester) async {
    micBusy = true;
    final state = await open(tester);

    await tester.tap(find.text('Start Tuning'));
    await settle(tester);
    expect(find.byType(NoticeDialog), findsOneWidget);
    expect(find.byIcon(Icons.phone_in_talk_rounded), findsOneWidget);
    expect(state().isListening, isFalse);

    await tester.tap(find.text('Try Again'));
    await settle(tester);
    expect(micStarts, 2);
    expect(find.byType(NoticeDialog), findsOneWidget);
    expect(state().isListening, isFalse);

    micBusy = false;
    await tester.tap(find.text('Try Again'));
    await settle(tester);
    expect(micStarts, 3);
    expect(find.byType(NoticeDialog), findsNothing);
    expect(state().isListening, isTrue);
    expect(state().micError, isNull);

    await tester.tap(find.text('Stop'));
    await settle(tester);
    expect(find.byType(NoticeDialog), findsNothing);
  });

  for (final (name, status) in [
    ('refused in the system prompt', denied),
    ('turned off earlier', permanentlyDenied),
  ]) {
    testWidgets('permission $name: the alert opens the app settings, and '
        'Start works once it is on', (tester) async {
      permission = status;
      final state = await open(tester);

      await tester.tap(find.text('Start Tuning'));
      await settle(tester);
      expect(find.byType(NoticeDialog), findsOneWidget);
      expect(find.byIcon(Icons.mic_off_rounded), findsOneWidget);
      expect(micStarts, 0);

      await tester.tap(find.text('Open Settings'));
      await settle(tester);
      expect(permissionCalls, contains('openAppSettings'));
      expect(find.byType(NoticeDialog), findsNothing);

      permission = granted;
      await tester.tap(find.text('Start Tuning'));
      await settle(tester);
      expect(find.byType(NoticeDialog), findsNothing);
      expect(state().isListening, isTrue);

      await tester.tap(find.text('Stop'));
      await settle(tester);
    });
  }

  testWidgets('a mic lost while settings are open: the alert covers the sheet, '
      'and closing it leaves the sheet up', (tester) async {
    final state = await open(tester);
    await tester.tap(find.text('Start Tuning'));
    await settle(tester);
    expect(state().isListening, isTrue);

    await tester.tap(find.byIcon(Icons.tune_rounded));
    await settle(tester);
    expect(find.byType(BottomSheet), findsOneWidget);

    mic.error(code: '-1', message: 'PlatformError');
    await settle(tester);
    expect(find.byType(NoticeDialog), findsOneWidget);
    expect(state().isListening, isFalse);

    await tester.tap(find.text('Cancel'));
    await settle(tester);
    expect(find.byType(NoticeDialog), findsNothing);
    expect(find.byType(BottomSheet), findsOneWidget);
  });
}
