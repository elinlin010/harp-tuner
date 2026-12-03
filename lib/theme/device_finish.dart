import 'package:flutter/material.dart';

import 'app_theme.dart';

// ── Device layout finishes ────────────────────────────────────────────────────
//  The device layout draws Harpie as a handheld tuner: a moulded case with a
//  backlit screen, a light strip, the string rail in a recess, two big keys, a
//  speaker grille and a settings knob. Every theme has a finish for it, held
//  here so the classic layout's TunerThemeData stays unchanged.
//
//  Values come from the v2.5 design mockups (Maple, Linen, Mahogany, Walnut,
//  Blueprint, Void) and v2 (Charcoal, Cobalt); Spruce and Milk follow their
//  closest mocked sibling (Maple, Linen).

/// One indicator light: lit radial gradient (white → [bright] → [base]) with
/// a [glow] halo, and the unlit lens ([offHigh] → [offLow]).
class DeviceLed {
  final Color bright;
  final Color base;
  final Color glow;
  final Color offHigh;
  final Color offLow;

  const DeviceLed(this.bright, this.base, this.glow,
      [this.offHigh = const Color(0xFF3A3A3A),
      this.offLow = const Color(0xFF141414)]);
}

class DeviceFinish {
  // Case
  final Color caseTop;
  final Color caseBottom;
  final Color caseStroke;
  final double caseStrokeWidth;
  final Color caseShadow;

  /// Wood grain over the case (wood themes only).
  final bool grain;
  final bool darkGrain;

  // Screen
  final Color bezel;
  final List<Color> lcd; // radial: centre, mid, edge
  final Color ink; // everything drawn on the screen

  // Silkscreen print on the case (♭/♯ marks, labels, brand)
  final Color silk;

  // String recess and grille
  final Color recess;
  final Color recessShade; // inner shadow at the top of the recess
  final Color hole;
  final Color holeHighlight;

  // Keys
  final Gradient keyUp;
  final Gradient keyDown;
  final Color keyLip;
  final Color iconOn;
  final Color? iconOnGlow;
  final Color iconOff;

  // Lights
  final DeviceLed ledFlat;
  final DeviceLed ledTune;
  final DeviceLed ledSharp;

  // Settings knob
  final Gradient knob;
  final Color knobIcon;

  const DeviceFinish({
    required this.caseTop,
    required this.caseBottom,
    required this.caseStroke,
    this.caseStrokeWidth = 1.5,
    required this.caseShadow,
    this.grain = false,
    this.darkGrain = false,
    required this.bezel,
    required this.lcd,
    required this.ink,
    required this.silk,
    required this.recess,
    required this.recessShade,
    required this.hole,
    required this.holeHighlight,
    required this.keyUp,
    required this.keyDown,
    required this.keyLip,
    required this.iconOn,
    this.iconOnGlow,
    required this.iconOff,
    required this.ledFlat,
    required this.ledTune,
    required this.ledSharp,
    required this.knob,
    required this.knobIcon,
  });
}

extension DeviceFinishTheme on TunerThemeData {
  /// This theme's finish for the device layout.
  DeviceFinish get device => DeviceFinishes.byId[id] ?? DeviceFinishes.linen;
}

class DeviceFinishes {
  DeviceFinishes._();

  // ── Shared parts ──────────────────────────────────────────────────────────

  static const _goldKey = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      Color(0xFF8A6420),
      Color(0xFFE6C66E),
      Color(0xFFB8892E),
      Color(0xFFF2D98A),
      Color(0xFF9A7228),
    ],
    stops: [0, 0.32, 0.52, 0.74, 1],
  );

  static const _goldKnob = RadialGradient(
    center: Alignment(-0.24, -0.4),
    radius: 0.9,
    colors: [
      Color(0xFFFFF6D8),
      Color(0xFFE6C66E),
      Color(0xFFB8892E),
      Color(0xFF8A6420),
    ],
    stops: [0, 0.3, 0.75, 1],
  );

  static const _silverKnob = RadialGradient(
    center: Alignment(-0.24, -0.4),
    radius: 0.9,
    colors: [
      Color(0xFFFFFFFF),
      Color(0xFFDFE2E6),
      Color(0xFF9EA3AB),
      Color(0xFF6D727A),
    ],
    stops: [0, 0.3, 0.75, 1],
  );

  static const _graphiteKnob = RadialGradient(
    center: Alignment(-0.24, -0.4),
    radius: 0.9,
    colors: [Color(0xFF6A6A6A), Color(0xFF3A3A3A), Color(0xFF1A1A1A)],
    stops: [0, 0.4, 1],
  );

  static LinearGradient _vertical(List<Color> colors,
          [List<double> stops = const [0, 0.6, 1]]) =>
      LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: colors,
        stops: stops,
      );

  static const _ivoryKeyColors = [
    Color(0xFFFFFAF0),
    Color(0xFFF6EAD0),
    Color(0xFFEAD9B6),
  ];
  static const _greyKeyUp = [
    Color(0xFFF5F6F8),
    Color(0xFFDFE2E6),
    Color(0xFFCCD0D5),
  ];
  static const _greyKeyDown = [
    Color(0xFFC3C7CC),
    Color(0xFFCFD2D6),
    Color(0xFFD4D7DB),
  ];
  static const _amberLcd = [
    Color(0xFFF3B866),
    Color(0xFFE2A04E),
    Color(0xFFB9772F),
  ];
  static const _creamLcd = [
    Color(0xFFFBF1D8),
    Color(0xFFF3E2BB),
    Color(0xFFDCC08A),
  ];

  // Light woods: blue / green / red lights.
  static const _woodLightFlat = DeviceLed(Color(0xFF5B8FD0), Color(0xFF2F5A8C),
      Color(0x8C4682DC), Color(0xFF2A3A52), Color(0xFF141C28));
  static const _woodLightTune = DeviceLed(Color(0xFF7FB07A), Color(0xFF3F7A4E),
      Color(0x99468C55), Color(0xFF2F4A35), Color(0xFF14231A));
  static const _woodLightSharp = DeviceLed(Color(0xFFE0584E), Color(0xFFA8322A),
      Color(0x8CC83C32), Color(0xFF5A2A26), Color(0xFF2A0F0D));

  // Hardware tuner: red / green / red, like a classic needle tuner.
  static const _red = DeviceLed(Color(0xFFFF4A36), Color(0xFFA8160B),
      Color(0xA6FF3C28), Color(0xFF6A2A26), Color(0xFF3A0D0A));
  static const _green = DeviceLed(Color(0xFF5FE07A), Color(0xFF127A35),
      Color(0x9946E66E), Color(0xFF2F4A35), Color(0xFF14231A));

  // ── Light ─────────────────────────────────────────────────────────────────

  static final maple = DeviceFinish(
    caseTop: const Color(0xFFE4C793),
    caseBottom: const Color(0xFFC9A264),
    caseStroke: const Color(0xFFB8892E),
    caseStrokeWidth: 2,
    caseShadow: const Color(0x475A320F),
    grain: true,
    bezel: const Color(0xFF3B2716),
    lcd: _creamLcd,
    ink: const Color(0xFF2B1709),
    silk: const Color(0xFF4A3018),
    recess: const Color(0xFFEAD6AE),
    recessShade: const Color(0x4D5A320F),
    hole: const Color(0xFF8A6436),
    holeHighlight: const Color(0x59FFF0D2),
    keyUp: _vertical(_ivoryKeyColors),
    keyDown: _goldKey,
    keyLip: const Color(0xFF9A7228),
    iconOn: const Color(0xFF2B1709),
    iconOff: const Color(0xFF5E4020),
    ledFlat: _woodLightFlat,
    ledTune: _woodLightTune,
    ledSharp: _woodLightSharp,
    knob: _goldKnob,
    knobIcon: const Color(0xFF2B1709),
  );

  static final spruce = DeviceFinish(
    caseTop: const Color(0xFFEECF94),
    caseBottom: const Color(0xFFC9984F),
    caseStroke: const Color(0xFF9A7228),
    caseStrokeWidth: 2,
    caseShadow: const Color(0x475A320F),
    grain: true,
    bezel: const Color(0xFF2E1E10),
    lcd: _creamLcd,
    ink: const Color(0xFF2B1709),
    silk: const Color(0xFF3E2812),
    recess: const Color(0xFFF0DCB0),
    recessShade: const Color(0x4D5A320F),
    hole: const Color(0xFF7A5426),
    holeHighlight: const Color(0x59FFF0D2),
    keyUp: _vertical(_ivoryKeyColors),
    keyDown: _goldKey,
    keyLip: const Color(0xFF8A6420),
    iconOn: const Color(0xFF2B1709),
    iconOff: const Color(0xFF5E4020),
    ledFlat: _woodLightFlat,
    ledTune: _woodLightTune,
    ledSharp: _woodLightSharp,
    knob: _goldKnob,
    knobIcon: const Color(0xFF2B1709),
  );

  static final linen = DeviceFinish(
    caseTop: const Color(0xFFFFFDF7),
    caseBottom: const Color(0xFFEDE8DE),
    caseStroke: const Color(0xFFC8BBAA),
    caseShadow: const Color(0x383C2D19),
    bezel: const Color(0xFF4A443C),
    lcd: const [Color(0xFFE6EAD8), Color(0xFFD5DBC4), Color(0xFFBAC2A7)],
    ink: const Color(0xFF1C1810),
    silk: const Color(0xFF4B4033),
    recess: const Color(0xFFE6E0D4),
    recessShade: const Color(0x383C2D19),
    hole: const Color(0xFFCFC4B2),
    holeHighlight: const Color(0x99FFFFFF),
    keyUp: _vertical(const [
      Color(0xFFFFFFFF),
      Color(0xFFF6F2EA),
      Color(0xFFE8E1D4),
    ]),
    keyDown: _vertical(const [Color(0xFFDDD5C6), Color(0xFFE6DFD2)], [0, 1]),
    keyLip: const Color(0xFFB7AA97),
    iconOn: const Color(0xFF2D7A4F),
    iconOff: const Color(0xFF6B5D4A),
    ledFlat: const DeviceLed(Color(0xFF6F9BE0), Color(0xFF2B5EA7),
        Color(0x803C6EC8), Color(0xFF3C4658), Color(0xFF1B212C)),
    ledTune: const DeviceLed(Color(0xFF6FD39A), Color(0xFF2D7A4F),
        Color(0x803CAA64), Color(0xFF33483A), Color(0xFF16211A)),
    ledSharp: const DeviceLed(Color(0xFFF0A060), Color(0xFFB85C1A),
        Color(0x80DC7828), Color(0xFF5A4030), Color(0xFF2A1C12)),
    knob: _silverKnob,
    knobIcon: const Color(0xFF2C2F34),
  );

  static final milk = DeviceFinish(
    caseTop: const Color(0xFFFFFFFF),
    caseBottom: const Color(0xFFF0EFE8),
    caseStroke: const Color(0xFFD8D4CC),
    caseShadow: const Color(0x2E000000),
    bezel: const Color(0xFF3A3936),
    lcd: const [Color(0xFFF2F2EE), Color(0xFFE4E4DE), Color(0xFFCACAC2)],
    ink: const Color(0xFF1A1A18),
    silk: const Color(0xFF3A3936),
    recess: const Color(0xFFF0EFE8),
    recessShade: const Color(0x2E000000),
    hole: const Color(0xFFCFCCC4),
    holeHighlight: const Color(0xB3FFFFFF),
    keyUp: _vertical(const [
      Color(0xFFFFFFFF),
      Color(0xFFF7F7F4),
      Color(0xFFEAE9E4),
    ]),
    keyDown: _vertical(const [Color(0xFFE2E0DA), Color(0xFFEAE8E2)], [0, 1]),
    keyLip: const Color(0xFFBDB9B0),
    iconOn: const Color(0xFF1A7A50),
    iconOff: const Color(0xFF5C5A54),
    ledFlat: const DeviceLed(Color(0xFF6F9BE0), Color(0xFF1D5CAA),
        Color(0x803C6EC8), Color(0xFF3C4658), Color(0xFF1B212C)),
    ledTune: const DeviceLed(Color(0xFF6FD39A), Color(0xFF1A7A50),
        Color(0x803CAA64), Color(0xFF33483A), Color(0xFF16211A)),
    ledSharp: const DeviceLed(Color(0xFFF09A70), Color(0xFFCC4420),
        Color(0x80DC5A28), Color(0xFF5A4030), Color(0xFF2A1C12)),
    knob: _silverKnob,
    knobIcon: const Color(0xFF2C2F34),
  );

  static final cobalt = DeviceFinish(
    caseTop: const Color(0xFF4A88CB),
    caseBottom: const Color(0xFF225690),
    caseStroke: const Color(0x29FFFFFF),
    caseShadow: const Color(0x8C000000),
    bezel: const Color(0xFF0D0D0E),
    lcd: _amberLcd,
    ink: const Color(0xFF33281C),
    silk: const Color(0xFFEEF4FB),
    // A light label plate, so the rail's note names read on it.
    recess: const Color(0xFFE3EBF4),
    recessShade: const Color(0x80000000),
    hole: const Color(0xFF173C66),
    holeHighlight: const Color(0x1AFFFFFF),
    keyUp: _vertical(_greyKeyUp),
    keyDown: _vertical(_greyKeyDown),
    keyLip: const Color(0xFF7D828A),
    iconOn: const Color(0xFF0F8A3A),
    iconOnGlow: const Color(0xCC28DC64),
    iconOff: const Color(0xFF3A3D43),
    ledFlat: _red,
    ledTune: _green,
    ledSharp: _red,
    knob: _silverKnob,
    knobIcon: const Color(0xFF2C2F34),
  );

  // ── Dark ──────────────────────────────────────────────────────────────────

  static const _darkWoodFlat = DeviceLed(Color(0xFFB8D2F4), Color(0xFF92B6E8),
      Color(0x8092B6E8));
  static const _darkWoodTune = DeviceLed(Color(0xFFA8DDB2), Color(0xFF7CC08A),
      Color(0x8C7CC08A));

  static final mahogany = DeviceFinish(
    caseTop: const Color(0xFF6A2E1C),
    caseBottom: const Color(0xFF3E180E),
    caseStroke: const Color(0xFFB08236),
    caseStrokeWidth: 2,
    caseShadow: const Color(0x99000000),
    grain: true,
    darkGrain: true,
    bezel: const Color(0xFF1A0905),
    lcd: const [Color(0xFF3D1F13), Color(0xFF2B140C), Color(0xFF1A0A05)],
    ink: const Color(0xFFF8E6CE),
    silk: const Color(0xFFE2BD98),
    recess: const Color(0xFF2A110A),
    recessShade: const Color(0x99000000),
    hole: const Color(0xFF1E0A05),
    holeHighlight: const Color(0x14FFD296),
    keyUp: _vertical(const [
      Color(0xFF6E3422),
      Color(0xFF592918),
      Color(0xFF47200F),
    ]),
    keyDown: _goldKey,
    keyLip: const Color(0xFF250D06),
    iconOn: const Color(0xFF2B1709),
    iconOff: const Color(0xFFE2BD98),
    ledFlat: _darkWoodFlat,
    ledTune: _darkWoodTune,
    ledSharp: const DeviceLed(Color(0xFFF8B8A2), Color(0xFFF29274),
        Color(0x80F29274)),
    knob: _goldKnob,
    knobIcon: const Color(0xFF2B1709),
  );

  static final walnut = DeviceFinish(
    caseTop: const Color(0xFF5C3C22),
    caseBottom: const Color(0xFF33200F),
    caseStroke: const Color(0xFF9A7228),
    caseStrokeWidth: 2,
    caseShadow: const Color(0x99000000),
    grain: true,
    darkGrain: true,
    bezel: const Color(0xFF150C06),
    lcd: const [Color(0xFF35261A), Color(0xFF251A10), Color(0xFF160F08)],
    ink: const Color(0xFFF5E6C6),
    silk: const Color(0xFFD6BB8A),
    recess: const Color(0xFF22150B),
    recessShade: const Color(0x99000000),
    hole: const Color(0xFF170D06),
    holeHighlight: const Color(0x14FFD296),
    keyUp: _vertical(const [
      Color(0xFF634428),
      Color(0xFF4F351E),
      Color(0xFF3E2814),
    ]),
    keyDown: _goldKey,
    keyLip: const Color(0xFF1C1108),
    iconOn: const Color(0xFF2B1709),
    iconOff: const Color(0xFFD6BB8A),
    ledFlat: const DeviceLed(Color(0xFFB0CCF0), Color(0xFF86AEDF),
        Color(0x8086AEDF)),
    ledTune: _darkWoodTune,
    ledSharp: const DeviceLed(Color(0xFFF2AE98), Color(0xFFE57A60),
        Color(0x80E57A60)),
    knob: _goldKnob,
    knobIcon: const Color(0xFF2B1709),
  );

  static final blueprint = DeviceFinish(
    caseTop: const Color(0xFF2E4870),
    caseBottom: const Color(0xFF1B2B45),
    caseStroke: const Color(0xFF4A6890),
    caseShadow: const Color(0x80000000),
    bezel: const Color(0xFF0C1526),
    lcd: const [Color(0xFF22395C), Color(0xFF192B47), Color(0xFF101D33)],
    ink: const Color(0xFFE8F4FF),
    silk: const Color(0xFF8FB8D8),
    recess: const Color(0xFF15233A),
    recessShade: const Color(0x99000000),
    hole: const Color(0xFF0F1A2C),
    holeHighlight: const Color(0x1F8FB8D8),
    keyUp: _vertical(const [
      Color(0xFF3A5A86),
      Color(0xFF2E4870),
      Color(0xFF263D60),
    ]),
    keyDown: _vertical(const [Color(0xFF1F3354), Color(0xFF24395C)], [0, 1]),
    keyLip: const Color(0xFF0C1526),
    iconOn: const Color(0xFF4DCEA0),
    iconOnGlow: const Color(0x994DCEA0),
    iconOff: const Color(0xFF8FB8D8),
    ledFlat: const DeviceLed(Color(0xFFA8DCFF), Color(0xFF60C0FF),
        Color(0x8060C0FF)),
    ledTune: const DeviceLed(Color(0xFF9AE8CA), Color(0xFF4DCEA0),
        Color(0x804DCEA0)),
    ledSharp: const DeviceLed(Color(0xFFFFB898), Color(0xFFFF8050),
        Color(0x80FF8050)),
    knob: _silverKnob,
    knobIcon: const Color(0xFF2C2F34),
  );

  static final void_ = DeviceFinish(
    caseTop: const Color(0xFF202020),
    caseBottom: const Color(0xFF111111),
    caseStroke: const Color(0xFF404040),
    caseShadow: const Color(0x00000000),
    bezel: const Color(0xFF000000),
    lcd: const [Color(0xFF161616), Color(0xFF0D0D0D), Color(0xFF050505)],
    ink: const Color(0xFFF0F0F0),
    silk: const Color(0xFFAAAAAA),
    recess: const Color(0xFF0A0A0A),
    recessShade: const Color(0x99000000),
    hole: const Color(0xFF050505),
    holeHighlight: const Color(0x0FFFFFFF),
    keyUp: _vertical(const [
      Color(0xFF343434),
      Color(0xFF282828),
      Color(0xFF202020),
    ]),
    keyDown: _vertical(const [Color(0xFF151515), Color(0xFF1B1B1B)], [0, 1]),
    keyLip: const Color(0xFF050505),
    iconOn: const Color(0xFF00E676),
    iconOnGlow: const Color(0x8000E676),
    iconOff: const Color(0xFFAAAAAA),
    ledFlat: const DeviceLed(Color(0xFFA0E2FF), Color(0xFF40C4FF),
        Color(0x8040C4FF)),
    ledTune: const DeviceLed(Color(0xFF8AF5BC), Color(0xFF00E676),
        Color(0x8000E676)),
    ledSharp: const DeviceLed(Color(0xFFFFB070), Color(0xFFFF6D00),
        Color(0x80FF6D00)),
    knob: _graphiteKnob,
    knobIcon: const Color(0xFFF0F0F0),
  );

  static final charcoal = DeviceFinish(
    caseTop: const Color(0xFF4A4C51),
    caseBottom: const Color(0xFF27282B),
    caseStroke: const Color(0x29FFFFFF),
    caseShadow: const Color(0x8C000000),
    bezel: const Color(0xFF0D0D0E),
    lcd: _amberLcd,
    ink: const Color(0xFF33281C),
    silk: const Color(0xFFC9CDD3),
    recess: const Color(0xFF1E1F22),
    recessShade: const Color(0x99000000),
    hole: const Color(0xFF121315),
    holeHighlight: const Color(0x1AFFFFFF),
    keyUp: _vertical(_greyKeyUp),
    keyDown: _vertical(_greyKeyDown),
    keyLip: const Color(0xFF7D828A),
    iconOn: const Color(0xFF0F8A3A),
    iconOnGlow: const Color(0xCC28DC64),
    iconOff: const Color(0xFF3A3D43),
    ledFlat: _red,
    ledTune: _green,
    ledSharp: _red,
    knob: _silverKnob,
    knobIcon: const Color(0xFF2C2F34),
  );

  static final byId = <String, DeviceFinish>{
    'maple': maple,
    'spruce': spruce,
    'linen': linen,
    'milk': milk,
    'cobalt': cobalt,
    'mahogany': mahogany,
    'walnut': walnut,
    'blueprint': blueprint,
    'void': void_,
    'charcoal': charcoal,
  };
}
