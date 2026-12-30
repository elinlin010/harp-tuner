// Renders App Store / Google Play screenshots of the real TunerScreen.
//
// Not part of the regular suite (it needs real fonts on disk). Run through
// tool/store_screenshots/generate.sh, which downloads the fonts and passes:
//   --dart-define=FONT_DIR=...     Noto Sans TC/SC/JP/KR TTFs (Outfit is bundled)
//   --dart-define=ICON_FONT=...    Flutter's MaterialIcons-Regular.otf
//   --dart-define=OUT_DIR=...      where raw PNGs are written
//   --dart-define=LOCALE=en        one of the app's locales (en, de, fr, it, es, nl, pl, cs, sv, sr, ja, ko, zh, zh_TW)
//   --dart-define=DEVICES=...      optional comma list of device ids (default: all)

// ignore_for_file: invalid_use_of_visible_for_testing_member

import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:harp_tuner/data/harp_presets.dart';
import 'package:harp_tuner/l10n/app_localizations.dart';
import 'package:harp_tuner/models/harp_string_model.dart';
import 'package:harp_tuner/models/harp_type.dart';
import 'package:harp_tuner/providers/layout_provider.dart';
import 'package:harp_tuner/providers/locale_provider.dart';
import 'package:harp_tuner/providers/tuner_provider.dart';
import 'package:harp_tuner/screens/tuner_screen.dart';
import 'package:harp_tuner/services/feedback_service.dart';
import 'package:harp_tuner/theme/app_theme.dart';
import 'package:harp_tuner/theme/theme_provider.dart';
import 'package:harp_tuner/utils/music_utils.dart';
import 'package:harp_tuner/widgets/device_tuner.dart';
import 'package:harp_tuner/widgets/wood_surface.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _fontDir = String.fromEnvironment('FONT_DIR');
const _iconFont = String.fromEnvironment('ICON_FONT');
const _outDir = String.fromEnvironment('OUT_DIR');
const _localeArg = String.fromEnvironment('LOCALE', defaultValue: 'en');
const _devicesArg = String.fromEnvironment('DEVICES');

// ── Devices ───────────────────────────────────────────────────────────────────

enum _Os { ios, android }

class _Device {
  final String id;
  final _Os os;
  final Size physical;
  final double dpr;
  final double topInset;
  final double bottomInset;

  const _Device(
    this.id,
    this.os,
    this.physical,
    this.dpr,
    this.topInset,
    this.bottomInset,
  );

  Size get logical => physical / dpr;
}

const _devices = [
  // App Store Connect: 6.9" iPhone (required), 6.5" iPhone, 13" iPad.
  _Device('ios_iphone_6.9', _Os.ios, Size(1320, 2868), 3, 62, 34),
  _Device('ios_iphone_6.5', _Os.ios, Size(1284, 2778), 3, 47, 34),
  _Device('ios_ipad_13', _Os.ios, Size(2064, 2752), 2, 24, 20),
  // Google Play phone: 9:16, 1080×1920.
  _Device('android_phone', _Os.android, Size(1080, 1920), 2.625, 24, 20),
];

// ── Scenes ────────────────────────────────────────────────────────────────────

class _Scene {
  final String id;
  final TunerThemeData theme;
  final TunerState state;
  final bool openSettings;

  const _Scene(this.id, this.theme, this.state, {this.openSettings = false});
}

List<HarpStringModel> _lever34() => HarpPresets.leverHarpWithCount(34);

// Nearest string to [hz] — labels use harp register numbering, so select by
// pitch instead.
HarpStringModel _string(List<HarpStringModel> s, double hz) => s.reduce(
  (a, b) => (a.frequency - hz).abs() <= (b.frequency - hz).abs() ? a : b,
);

TunerState _detected(
  HarpStringModel s,
  double cents, {
  HarpType? harp,
  bool reminder = false,
}) => TunerState(
  selectedHarp: harp ?? HarpType.leverHarp,
  preferFlats: true,
  isListening: true,
  showTuningReminder: reminder,
  detectedHz: s.frequency * pow(2, cents / 1200),
  closestNoteName: s.label,
  cents: cents,
);

// No instrument: a plain chromatic tuner, with sharps (the default without a
// harp) and no string rail. [hz] is the detected pitch.
TunerState _chromatic(double hz) {
  final info = MusicUtils.frequencyToNoteInfo(hz);
  return TunerState(
    preferFlats: false,
    isListening: true,
    showTuningReminder: false,
    detectedHz: hz,
    closestNoteName: info.noteName,
    cents: info.cents,
  );
}

List<_Scene> _scenes() {
  final lever = _lever34();
  final pedal = HarpPresets.pedalHarp;
  final ab4 = _string(lever, 415.30);
  final e5 = _string(lever, 622.25);
  final c5 = _string(lever, 523.25);
  final eb4 = _string(pedal, 311.13);
  return [
    _Scene('01_maple_in_tune', TunerThemes.maple, _detected(ab4, 2)),
    _Scene('02_mahogany_flat', TunerThemes.mahogany, _detected(e5, -24)),
    // Cobalt: the hardware-tuner look (plastic case, amber screen).
    _Scene('03_cobalt_sharp', TunerThemes.cobalt, _detected(c5, 19)),
    _Scene(
      '04_maple_themes',
      TunerThemes.maple,
      _detected(ab4, 2, reminder: true),
      openSettings: true,
    ),
    // F♯4, 3 cents sharp.
    _Scene(
      '05_linen_no_instrument',
      TunerThemes.linen,
      _chromatic(369.99 * pow(2, 3 / 1200)),
    ),
    _Scene(
      '06_blueprint_pedal_in_tune',
      TunerThemes.blueprint,
      _detected(eb4, -3, harp: HarpType.pedalHarp),
    ),
  ];
}

// ── App Store creative assets ─────────────────────────────────────────────────
//
// Product page header (21:9) and search results (3:2) art for iOS 27's App
// Store: marketing art, not screenshots. A headline and subline (from
// store/creative_assets/copy.json, per locale) beside the app's own Tuner
// layout (the handheld case, as a new install sees it), over a harp seen up
// close (neck, pins, full-height strings). Apple crops these per device and
// guarantees only an "art safe area" in the middle, so the text and the
// tuner's face (screen, lights and string rail) sit inside it; the keys
// below and the strings are background.

class _Creative {
  /// `header` or `search_results`: the key in copy.json and the file prefix.
  final String kind;
  final Size physical;

  /// Apple's art safe area, in physical pixels (App Store Connect →
  /// Creative assets specifications).
  final Rect safe;
  final TunerThemeData theme;

  const _Creative(this.kind, this.physical, this.safe, this.theme);

  String get id => '${kind}_${theme.id}_$_localeArg';

  // Every asset gets the same logical safe-area height, so the gauge has
  // the same proportions (arc vs note circle) in both.
  double get dpr => safe.height / 530;
  Size get logical => physical / dpr;
  Rect get safeLogical => Rect.fromLTWH(
    safe.left / dpr,
    safe.top / dpr,
    safe.width / dpr,
    safe.height / dpr,
  );
}

List<_Creative> _creatives() => [
  for (final theme in [TunerThemes.maple, TunerThemes.walnut]) ...[
    _Creative(
      'header',
      const Size(3840, 1646),
      const Rect.fromLTWH(1097, 493, 1646, 661),
      theme,
    ),
    _Creative(
      'search_results',
      const Size(3840, 2560),
      const Rect.fromLTWH(836, 765, 2168, 1030),
      theme,
    ),
  ],
];

// The Tuner layout's face: the case top down to the string rail's bottom
// edge (board y 532 in DeviceTuner). It must fit the safe area's height.
const _deviceFaceHeight = 532.0;

class _Banner extends StatefulWidget {
  final _Creative creative;
  final ({String title, String subtitle}) copy;
  const _Banner(this.creative, this.copy);

  @override
  State<_Banner> createState() => _BannerState();
}

class _BannerState extends State<_Banner> {
  // The full 40-string lever pool, so the strings span any banner width.
  final _strings = HarpPresets.leverPool;
  late final _target = _string(_strings, 415.30); // 3A♭ (A♭4), as in scene 01
  // The 34-string lever harp the device's rail shows, as in scene 01.
  final _railStrings = _lever34();
  late final _railTarget = _string(_railStrings, 415.30);
  // Lit after the first frame: the rail only scrolls to a string that
  // changes, so this centres it, as detection does in the app.
  HarpStringModel? _active;
  // Where the tuner landed, found after the first layout: the lit harp
  // string runs behind it.
  final _deviceKey = GlobalKey();
  double? _deviceCentreX;

  @override
  void initState() {
    super.initState();
    Future.microtask(() => setState(() => _active = _railTarget));
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final box = _deviceKey.currentContext!.findRenderObject() as RenderBox;
      setState(
        () =>
            _deviceCentreX = box.localToGlobal(box.size.center(Offset.zero)).dx,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.creative;
    final theme = c.theme;
    final safe = c.safeLogical;
    // The device at the size its face fills the safe area's height.
    final scale = safe.height / _deviceFaceHeight;
    final deviceSize = const Size(kDeviceWidth, kDeviceHeight) * scale;
    return ColoredBox(
      color: theme.bg,
      child: ThemedPageBackground(
        theme: theme,
        child: Stack(
          children: [
            // Background: a harp seen up close, its strings running the full
            // height from the neck, the lit string behind the tuner. It fills
            // every crop; nothing in it has to survive one.
            Positioned.fill(
              child: _HarpField(
                strings: _strings,
                lit: _target,
                centreX: _deviceCentreX ?? safe.center.dx,
                theme: theme,
              ),
            ),
            // Key art, centred in the safe area: headline and subline on
            // the left, the tuner on the right.
            Positioned.fromRect(
              rect: safe,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Flexible(
                    // A soft wash of the page colour behind the text, so the
                    // strings don't run through the letters.
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: theme.bg.withValues(alpha: 0.5),
                        borderRadius: BorderRadius.circular(80),
                        // Same colour, blurred outward: no visible edge.
                        boxShadow: [
                          BoxShadow(
                            color: theme.bg.withValues(alpha: 0.5),
                            blurRadius: 90,
                            spreadRadius: 10,
                          ),
                        ],
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 40,
                          vertical: 32,
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Lines break only at the copy's \n; a line too
                            // long for the column shrinks instead of wrapping.
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerLeft,
                              child: Text(
                                widget.copy.title,
                                softWrap: false,
                                style: theme
                                    .sans(
                                      84,
                                      weight: FontWeight.w600,
                                      color: theme.textPrimary,
                                    )
                                    .copyWith(height: 1.08, letterSpacing: -1),
                              ),
                            ),
                            const SizedBox(height: 22),
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerLeft,
                              child: Text(
                                widget.copy.subtitle,
                                softWrap: false,
                                style: theme.sans(
                                  44,
                                  weight: FontWeight.w500,
                                  color: theme.textSecondary,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 24),
                  // The Tuner layout, as the app draws it, listening and in
                  // tune. Its face fills the safe area's height; the keys
                  // hang below it, outside the safe area but in the banner.
                  SizedBox(
                    width: deviceSize.width,
                    height: safe.height,
                    child: OverflowBox(
                      alignment: Alignment.topCenter,
                      maxHeight: deviceSize.height,
                      child: SizedBox.fromSize(
                        key: _deviceKey,
                        size: deviceSize,
                        child: DeviceTuner(
                          cents: 2,
                          noteName: _railTarget.label,
                          isListening: true,
                          isStale: false,
                          harp: HarpType.leverHarp,
                          leverStringCount: _railStrings.length,
                          a4Hz: 440,
                          strings: _railStrings,
                          activeString: _active,
                          theme: theme,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Harp neck across the top with a tuning pin per string, and the strings
/// hanging to the bottom edge, in the app's string colours (C, F, others).
/// The [lit] string sits at [centreX], lit and glowing as in the app's string
/// rail. Sized for banners about 1320 logical px tall, so strings stay
/// visible when the App Store shows the art ~240 pt tall.
class _HarpField extends StatelessWidget {
  final List<HarpStringModel> strings;
  final HarpStringModel lit;
  final double centreX;
  final TunerThemeData theme;

  const _HarpField({
    required this.strings,
    required this.lit,
    required this.centreX,
    required this.theme,
  });

  static const _railTop = 70.0;
  static const _railHeight = 34.0;
  static const _pin = 22.0;
  static const _string = 7.0;
  static const _litString = 10.0;

  Color _colour(HarpStringModel s) => switch (s.note) {
    NoteName.c => theme.stringC,
    NoteName.f => theme.stringF,
    _ => theme.stringNatural,
  };

  Color _litColour(HarpStringModel s) {
    final wood = theme.wood;
    return switch (s.note) {
          NoteName.c => wood?.activeC,
          NoteName.f => wood?.activeF,
          _ => wood?.activeNatural,
        } ??
        _colour(s);
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) {
        final width = box.maxWidth;
        final idx = strings.indexOf(lit);
        // Spacing that reaches both edges from the lit string at centreX.
        final spacing = max(
          centreX / max(idx, 1),
          (width - centreX) / max(strings.length - 1 - idx, 1),
        );
        final neck = theme.neck;
        final railFill = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: neck.colors,
        );
        final railEdges = DecoratedBox(
          position: DecorationPosition.foreground,
          decoration: BoxDecoration(
            border: Border(
              top: BorderSide(color: neck.edgeTop, width: 2),
              bottom: BorderSide(color: neck.edgeBottom, width: 2),
            ),
          ),
        );
        final stringTop = _railTop + _railHeight / 2;
        final natural = lit.note != NoteName.c && lit.note != NoteName.f;
        final glow = natural && theme.wood?.activeNaturalGlow != null
            ? theme.wood!.activeNaturalGlow!.withValues(
                alpha: theme.wood!.activeNaturalGlowOpacity,
              )
            : _litColour(lit).withValues(alpha: 0.6);
        return Stack(
          clipBehavior: Clip.hardEdge,
          children: [
            for (var i = 0; i < strings.length; i++)
              () {
                final s = strings[i];
                final x = centreX + (i - idx) * spacing;
                final isLit = s == lit;
                final w = isLit ? _litString : _string;
                // Softer than in the app: background behind the text.
                final alpha = switch (s.note) {
                  NoteName.c || NoteName.f => 0.55,
                  _ => 0.38,
                };
                return Positioned(
                  left: x - w / 2,
                  top: stringTop,
                  bottom: 0,
                  width: w,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: isLit
                          ? _litColour(s)
                          : _colour(s).withValues(alpha: alpha),
                      borderRadius: BorderRadius.circular(w / 2),
                      boxShadow: isLit
                          ? [
                              BoxShadow(
                                color: glow,
                                blurRadius: 36,
                                spreadRadius: 6,
                              ),
                            ]
                          : null,
                    ),
                  ),
                );
              }(),
            // The neck rail, over the string tops.
            Positioned(
              left: 0,
              right: 0,
              top: _railTop,
              height: _railHeight,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: neck.grain ? null : railFill,
                  boxShadow: [
                    BoxShadow(
                      color: neck.shadow,
                      blurRadius: 14,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: neck.grain
                    ? WoodSurface(
                        gradient: railFill,
                        dark: neck.darkGrain,
                        child: railEdges,
                      )
                    : railEdges,
              ),
            ),
            for (var i = 0; i < strings.length; i++)
              Positioned(
                left: centreX + (i - idx) * spacing - _pin / 2,
                top: stringTop - _pin / 2,
                width: _pin,
                height: _pin,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: neck.pin,
                    boxShadow: [neck.pinShadow],
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

// Starts idle, then switches to the scene state so the string visualizer
// scrolls its active string into view (it only scrolls on change).
class _SceneNotifier extends TunerNotifier {
  _SceneNotifier(this.target);
  final TunerState target;

  @override
  TunerState build() {
    if (target.tunerMode == TunerMode.reference) {
      // Reference mode only nudges an off-screen string into view (it
      // doesn't recentre under the user's finger), so centre it via auto
      // mode first, then switch.
      Future.microtask(
        () => setStateForTest(target.copyWith(tunerMode: TunerMode.auto)),
      );
      Future.delayed(
        const Duration(milliseconds: 600),
        () => setStateForTest(target),
      );
    } else {
      Future.microtask(() => setStateForTest(target));
    }
    // Same listening/reminder flags as the target, so the switch doesn't
    // trigger the tuning-reminder snackbar.
    return TunerState(
      selectedHarp: target.selectedHarp,
      tunerMode: target.tunerMode,
      preferFlats: target.preferFlats,
      isListening: target.isListening,
      showTuningReminder: target.showTuningReminder,
    );
  }
}

class _FixedLocale extends LocaleNotifier {
  _FixedLocale(this.locale);
  final Locale locale;

  @override
  Locale build() => locale;
}

// ── Status bars ───────────────────────────────────────────────────────────────

class _StatusBar extends StatelessWidget {
  final _Os os;
  final double height;
  final TunerThemeData theme;

  const _StatusBar(this.os, this.height, this.theme);

  @override
  Widget build(BuildContext context) {
    final c = theme.textPrimary;
    final time = Text(
      '9:41',
      style: theme.sans(
        os == _Os.ios ? 17 : 14,
        weight: os == _Os.ios ? FontWeight.w600 : FontWeight.w500,
        color: c,
      ),
    );
    if (os == _Os.android) {
      return SizedBox(
        height: height,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              time,
              const Spacer(),
              Icon(Icons.wifi_rounded, size: 16, color: c),
              const SizedBox(width: 4),
              Icon(Icons.signal_cellular_4_bar_rounded, size: 15, color: c),
              const SizedBox(width: 4),
              Icon(Icons.battery_full_rounded, size: 16, color: c),
            ],
          ),
        ),
      );
    }
    return SizedBox(
      height: height,
      child: Padding(
        padding: EdgeInsets.only(
          left: height > 40 ? 52 : 24,
          right: height > 40 ? 36 : 20,
        ),
        child: Row(
          children: [
            time,
            const Spacer(),
            Icon(Icons.signal_cellular_alt_rounded, size: 18, color: c),
            const SizedBox(width: 5),
            Icon(Icons.wifi_rounded, size: 18, color: c),
            const SizedBox(width: 6),
            _IosBattery(c),
          ],
        ),
      ),
    );
  }
}

class _IosBattery extends StatelessWidget {
  final Color color;
  const _IosBattery(this.color);

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 25,
          height: 12,
          padding: const EdgeInsets.all(1.5),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(3.5),
            border: Border.all(color: color.withValues(alpha: 0.4), width: 1),
          ),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
        ),
        const SizedBox(width: 1),
        Container(
          width: 1.5,
          height: 4,
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.4),
            borderRadius: BorderRadius.circular(1),
          ),
        ),
      ],
    );
  }
}

class _HomeIndicator extends StatelessWidget {
  final _Device device;
  final TunerThemeData theme;
  const _HomeIndicator(this.device, this.theme);

  @override
  Widget build(BuildContext context) {
    final ios = device.os == _Os.ios;
    return SizedBox(
      height: device.bottomInset,
      child: Align(
        alignment: ios ? const Alignment(0, 0.55) : Alignment.center,
        child: Container(
          width: ios ? 140 : 108,
          height: ios ? 5 : 4,
          decoration: BoxDecoration(
            color: theme.textPrimary.withValues(alpha: ios ? 0.9 : 0.6),
            borderRadius: BorderRadius.circular(3),
          ),
        ),
      ),
    );
  }
}

// ── Harness ───────────────────────────────────────────────────────────────────

Locale _parseLocale(String s) {
  final parts = s.split('_');
  return parts.length == 1 ? Locale(parts[0]) : Locale(parts[0], parts[1]);
}

// Serves the app's bundled Outfit files (assets/google_fonts/) through the
// asset channel, so google_fonts loads them exactly as it does in the app (it
// throws in tests otherwise, since runtime fetching is off).
void _serveOutfitAsAssets() {
  const names = ['Light', 'Regular', 'Medium', 'SemiBold', 'Bold'];
  final files = {
    for (final name in names) 'assets/google_fonts/Outfit-$name.ttf',
  };
  final manifest = const StandardMessageCodec().encodeMessage({
    for (final key in files)
      key: [
        {'asset': key},
      ],
  });
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMessageHandler('flutter/assets', (message) async {
        final key = utf8.decode(
          message!.buffer.asUint8List(
            message.offsetInBytes,
            message.lengthInBytes,
          ),
        );
        if (key == 'AssetManifest.bin') return manifest;
        if (!files.contains(key)) return null;
        return ByteData.sublistView(await File(key).readAsBytes());
      });
}

Future<void> _loadFallbackFonts() async {
  Future<ByteData> read(String path) async =>
      ByteData.sublistView(await File(path).readAsBytes());

  // The app bundles its ♭/♮/♯ font (pubspec `fonts:`); flutter_test doesn't
  // load pubspec fonts, so register it here.
  final accidentals = FontLoader('NoteAccidentals');
  for (final w in [300, 400, 500, 600, 700]) {
    accidentals.addFont(read('assets/fonts/NoteAccidentals-$w.ttf'));
  }
  await accidentals.load();

  // google_fonts styles fall back to the bare family name. Registering a CJK
  // face there supplies Chinese, Japanese and Korean glyphs, as the OS
  // fallback does on device (each language in its own forms: TC has no
  // Hangul, and its kanji differ from Japanese ones).
  final cjk = switch (_localeArg) {
    'zh' => 'NotoSansSC',
    'ja' => 'NotoSansJP',
    'ko' => 'NotoSansKR',
    _ => 'NotoSansTC',
  };
  final fallback = FontLoader('Outfit');
  for (final w in [400, 500, 700]) {
    fallback.addFont(read('$_fontDir/$cjk-$w.ttf'));
  }
  await fallback.load();
  await (FontLoader('MaterialIcons')..addFont(read(_iconFont))).load();
}

void main() {
  final locale = _parseLocale(_localeArg);
  final wanted = _devicesArg.isEmpty ? null : _devicesArg.split(',').toSet();

  setUpAll(() async {
    if (_fontDir.isEmpty || _iconFont.isEmpty || _outDir.isEmpty) {
      fail('Run via tool/store_screenshots/generate.sh');
    }
    GoogleFonts.config.allowRuntimeFetching = false;
    FeedbackService.instance.availableForTest = true;
    _serveOutfitAsAssets();
    // Load every weight up front, in the real zone: loads started inside a
    // testWidgets body can't complete there.
    for (final w in [300, 400, 500, 600, 700]) {
      GoogleFonts.outfit(fontWeight: FontWeight.values[w ~/ 100 - 1]);
    }
    await GoogleFonts.pendingFonts();
    await _loadFallbackFonts();
  });

  for (final device in _devices) {
    if (wanted != null && !wanted.contains(device.id)) continue;
    for (final scene in _scenes()) {
      testWidgets('${device.id} $_localeArg ${scene.id}', (tester) async {
        final view = tester.view;
        view.physicalSize = device.physical;
        view.devicePixelRatio = device.dpr;
        final insets = FakeViewPadding(
          top: device.topInset * device.dpr,
          bottom: device.bottomInset * device.dpr,
        );
        view.padding = insets;
        view.viewPadding = insets;
        // flutter_test draws shadows unblurred by default (for stable
        // goldens). Store shots must match the device: blur them. Restored
        // before the test ends; the binding checks it.
        debugDisableShadows = false;
        // Pins the needle and every pulse to a steady frame.
        tester.platformDispatcher.accessibilityFeaturesTestValue =
            const FakeAccessibilityFeatures(disableAnimations: true);
        addTearDown(() {
          view.reset();
          tester.platformDispatcher.clearAccessibilityFeaturesTestValue();
        });

        SharedPreferences.setMockInitialValues({
          'theme_id': scene.theme.id,
          'app_locale': _localeArg,
          // The harness isn't under test/, so test/flutter_test_config.dart
          // doesn't switch the one-time device layout offer off: mark it seen,
          // or its dialog covers every scene and blocks the settings tap.
          LayoutNotifier.kOfferSeenKey: true,
        });
        // As a new install sees the app: the Tuner (device) layout, and no
        // layout picker in Settings.

        final boundary = GlobalKey();
        final theme = scene.theme;
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              startupThemeProvider.overrideWithValue(theme),
              tunerProvider.overrideWith(() => _SceneNotifier(scene.state)),
              localeProvider.overrideWith(() => _FixedLocale(locale)),
              startupCohortProvider.overrideWithValue(InstallCohort.fresh),
            ],
            child: RepaintBoundary(
              key: boundary,
              child: MaterialApp(
                debugShowCheckedModeBanner: false,
                theme: AppTheme.dark,
                localizationsDelegates: AppLocalizations.localizationsDelegates,
                supportedLocales: AppLocalizations.supportedLocales,
                locale: locale,
                builder: (context, child) => Material(
                  type: MaterialType.transparency,
                  child: Stack(
                    children: [
                      child!,
                      Positioned(
                        top: 0,
                        left: 0,
                        right: 0,
                        child: _StatusBar(device.os, device.topInset, theme),
                      ),
                      Positioned(
                        bottom: 0,
                        left: 0,
                        right: 0,
                        child: _HomeIndicator(device, theme),
                      ),
                    ],
                  ),
                ),
                home: const TunerScreen(),
              ),
            ),
          ),
        );
        // Let the string rail finish scrolling to the active string.
        for (var i = 0; i < 6; i++) {
          await tester.pump(const Duration(milliseconds: 200));
        }

        if (scene.openSettings) {
          await tester.tap(find.byIcon(Icons.settings_rounded));
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 600));
          // Scroll so the sheet opens on a row boundary with the whole theme
          // picker (swatches and names) in view: on the highest of these rows
          // where it fits — the Pedal Harp row (the iPad's sheet reaches its
          // end before a lower row gets to the top), the Tuning Reminder row,
          // the Note section, or one of the Note rows below it (the Google
          // Play phone is too short for Note → A4 → Theme). Scrolling to an
          // arbitrary offset would cut a row in half at the top.
          final l10n = AppLocalizations.of(
            tester.element(find.byType(TunerScreen)),
          )!;
          // The sheet's own (vertical) scroll view: the string rails in
          // the layout picker's pictures scroll too.
          final sheet = find
              .byWidgetPredicate(
                (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
              )
              .last;
          final picker = find.ancestor(
            of: find.text(TunerThemes.maple.displayName),
            matching: find.byType(Wrap),
          );
          // The home indicator is drawn over the bottom inset.
          final visibleBottom = min(
            tester.getBottomLeft(sheet).dy,
            device.logical.height - device.bottomInset,
          );
          for (final label in [
            l10n.harpTypePedalHarp,
            l10n.settingsShowReminderToggle,
            l10n.settingsNoteDisplayLabel,
            l10n.settingsAlwaysShowFlatsToggle,
            l10n.settingsShowScientificOctaveToggle,
            l10n.settingsA4CalibLabel,
          ]) {
            await tester.runAsync(
              () => Scrollable.ensureVisible(tester.element(find.text(label))),
            );
            await tester.pump();
            // Back off to the row's top padding. (A drag this short would
            // register as a tap on whatever row sits under it.)
            final position = tester.state<ScrollableState>(sheet).position;
            position.jumpTo(max(0.0, position.pixels - 14));
            await tester.pump(const Duration(milliseconds: 300));
            if (tester.getBottomLeft(picker).dy + 12 <= visibleBottom) break;
          }
          expect(
            tester.getBottomLeft(picker).dy,
            lessThanOrEqualTo(visibleBottom),
            reason: 'theme picker cut off',
          );
        }
        expect(tester.takeException(), isNull);

        final render =
            boundary.currentContext!.findRenderObject()!
                as RenderRepaintBoundary;
        // Start the capture in the test zone, await it in the real one — the
        // same split flutter_test's golden matcher uses (starting it inside
        // runAsync never completes).
        final capture = render.toImage(pixelRatio: device.dpr);
        final bytes = await tester.runAsync(() async {
          final image = await capture;
          final data = await image.toByteData(format: ui.ImageByteFormat.png);
          image.dispose();
          return data!.buffer.asUint8List();
        });
        debugDisableShadows = true;
        final file = File('$_outDir/${device.id}/$_localeArg/${scene.id}.png');
        // Sync IO: async IO never completes inside the fake-async test zone.
        file.parent.createSync(recursive: true);
        file.writeAsBytesSync(bytes!);
      });
    }
  }

  // Language-neutral, so only with the English run.
  // Marketing copy per locale; only locales listed in copy.json get art.
  final copyFile = File('store/creative_assets/copy.json');
  final allCopy = copyFile.existsSync()
      ? jsonDecode(copyFile.readAsStringSync()) as Map<String, dynamic>
      : <String, dynamic>{};
  final localeCopy = allCopy[_localeArg] as Map<String, dynamic>?;
  if (localeCopy != null && (wanted == null || wanted.contains('creative'))) {
    for (final creative in _creatives()) {
      testWidgets('creative ${creative.id}', (tester) async {
        final view = tester.view;
        view.physicalSize = creative.physical;
        view.devicePixelRatio = creative.dpr;
        view.padding = FakeViewPadding.zero;
        view.viewPadding = FakeViewPadding.zero;
        debugDisableShadows = false;
        tester.platformDispatcher.accessibilityFeaturesTestValue =
            const FakeAccessibilityFeatures(disableAnimations: true);
        addTearDown(() {
          view.reset();
          tester.platformDispatcher.clearAccessibilityFeaturesTestValue();
        });

        final boundary = GlobalKey();
        await tester.pumpWidget(
          RepaintBoundary(
            key: boundary,
            child: MaterialApp(
              debugShowCheckedModeBanner: false,
              theme: AppTheme.dark,
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              locale: locale,
              home: Material(
                type: MaterialType.transparency,
                child: _Banner(creative, (
                  title: localeCopy[creative.kind]['title'] as String,
                  subtitle: localeCopy[creative.kind]['subtitle'] as String,
                )),
              ),
            ),
          ),
        );
        for (var i = 0; i < 6; i++) {
          await tester.pump(const Duration(milliseconds: 200));
        }
        expect(tester.takeException(), isNull);
        // Key art inside the art safe area: every headline text, and the
        // tuner's face (its keys below may be cropped).
        final safe = creative.safeLogical.inflate(0.5);
        final device = tester.getRect(find.byType(DeviceTuner));
        final face = Rect.fromLTWH(
          device.left,
          device.top,
          device.width,
          device.height * _deviceFaceHeight / kDeviceHeight,
        );
        final texts = find.descendant(
          of: find.byType(_Banner),
          matching: find.byType(Text),
        );
        final headline = texts.evaluate().where(
          (e) => find
              .ancestor(
                of: find.byElementPredicate((x) => x == e),
                matching: find.byType(DeviceTuner),
              )
              .evaluate()
              .isEmpty,
        );
        expect(headline.length, 2);
        for (final r in [
          face,
          ...headline.map(
            (e) => tester.getRect(find.byElementPredicate((x) => x == e)),
          ),
        ]) {
          expect(
            safe.contains(r.topLeft) && safe.contains(r.bottomRight),
            isTrue,
            reason: '$r outside the art safe area $safe',
          );
        }
        expect(
          device.bottom,
          lessThanOrEqualTo(creative.logical.height),
          reason: 'tuner cut off at the bottom',
        );

        final render =
            boundary.currentContext!.findRenderObject()!
                as RenderRepaintBoundary;
        final capture = render.toImage(pixelRatio: creative.dpr);
        final bytes = await tester.runAsync(() async {
          final image = await capture;
          final data = await image.toByteData(format: ui.ImageByteFormat.png);
          image.dispose();
          return data!.buffer.asUint8List();
        });
        debugDisableShadows = true;
        final file = File('$_outDir/creative/${creative.id}.png');
        file.parent.createSync(recursive: true);
        file.writeAsBytesSync(bytes!);
      });
    }
  }
}
