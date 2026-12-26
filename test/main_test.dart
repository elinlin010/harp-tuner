import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:harp_tuner/main.dart' as app;
import 'package:harp_tuner/screens/tuner_screen.dart';

void main() {
  testWidgets('main() initializes and renders HarpTunerApp without error',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    app.main();
    await tester.pump();
    expect(tester.takeException(), isNull);
  });

  testWidgets('the app turns with the phone: it locks no orientation',
      (tester) async {
    final messenger = tester.binding.defaultBinaryMessenger;
    final calls = <String>[];
    messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      calls.add(call.method);
      return null;
    });
    addTearDown(() =>
        messenger.setMockMethodCallHandler(SystemChannels.platform, null));
    SharedPreferences.setMockInitialValues({});
    // In real time: main() waits for Firebase and the saved settings.
    await tester.runAsync(app.main);
    await tester.pump();
    expect(find.byType(TunerScreen), findsOneWidget);
    expect(calls, isNot(contains('SystemChrome.setPreferredOrientations')));
  });
}
