import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:harp_tuner/providers/layout_provider.dart';

/// Runs before every test file. The one-time device layout offer is a modal
/// dialog; it stays off so screen tests see the screen. Tests of the offer
/// itself turn it back on.
///
/// Outfit is bundled, so google_fonts really loads it in tests. A load that
/// finishes after a test's widget tree is gone schedules a frame and fails
/// the test ("An animation is still running"), so every weight is loaded
/// here, once, before any test starts. As in the app, nothing is downloaded.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  // ignore: invalid_use_of_visible_for_testing_member
  LayoutNotifier.offerEnabled = false;
  TestWidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = false;
  for (final w in [300, 400, 500, 600, 700]) {
    GoogleFonts.outfit(fontWeight: FontWeight.values[w ~/ 100 - 1]);
  }
  await GoogleFonts.pendingFonts();
  await testMain();
}
