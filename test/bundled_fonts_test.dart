import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

// Outfit ships inside the app and runtime fetching is off (main.dart), so a
// weight that isn't bundled throws at runtime. These tests keep the bundle and
// the code in step.

const _bundled = {
  300: 'Light',
  400: 'Regular',
  500: 'Medium',
  600: 'SemiBold',
  700: 'Bold',
};

void main() {
  test('main() turns off google_fonts runtime fetching', () {
    final main = File('lib/main.dart').readAsStringSync();
    expect(main, contains('GoogleFonts.config.allowRuntimeFetching = false'));
  });

  test('every Outfit weight in lib/ is bundled and declared in pubspec', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    for (final name in _bundled.values) {
      final path = 'assets/google_fonts/Outfit-$name.ttf';
      expect(File(path).existsSync(), isTrue, reason: '$path is missing');
      expect(pubspec, contains('- $path'), reason: '$path not in pubspec');
    }

    final named = {'normal': 400, 'bold': 700};
    final used = <int>{};
    for (final f in Directory('lib').listSync(recursive: true)) {
      if (f is! File || !f.path.endsWith('.dart')) continue;
      final src = f.readAsStringSync();
      for (final m in RegExp(r'FontWeight\.(w\d00|normal|bold)\b')
          .allMatches(src)) {
        final w = m.group(1)!;
        used.add(named[w] ?? int.parse(w.substring(1)));
      }
    }
    expect(used, isNotEmpty);
    expect(_bundled.keys, containsAll(used),
        reason: 'bundle assets/google_fonts/Outfit-<weight>.ttf for $used');
  });

  testWidgets('bundled Outfit loads with runtime fetching off',
      (tester) async {
    GoogleFonts.config.allowRuntimeFetching = false;
    await tester.runAsync(() async {
      for (final w in _bundled.keys) {
        GoogleFonts.outfit(fontWeight: FontWeight.values[w ~/ 100 - 1]);
      }
      // The Material text theme the app builds on (main.dart).
      GoogleFonts.outfitTextTheme(ThemeData.light().textTheme);
      // Throws if any requested weight isn't in the asset bundle.
      await GoogleFonts.pendingFonts();
    });
  });
}
