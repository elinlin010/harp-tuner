import 'dart:async';

import 'package:harp_tuner/providers/layout_provider.dart';

/// Runs before every test file. The one-time device layout offer is a modal
/// dialog; it stays off so screen tests see the screen. Tests of the offer
/// itself turn it back on.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  // ignore: invalid_use_of_visible_for_testing_member
  LayoutNotifier.offerEnabled = false;
  await testMain();
}
