import 'dart:math';

import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';
import '../models/harp_string_model.dart';
import '../models/harp_type.dart';
import '../theme/app_theme.dart';
import '../theme/device_finish.dart';
import 'note_text.dart';
import 'settings_display.dart';
import 'string_visualizer.dart';
import 'wood_surface.dart';

// ── Device layout ─────────────────────────────────────────────────────────────
//  Harpie drawn as a handheld tuner (design mockup v2/v2.5): one moulded case
//  holding a backlit screen (note, needle scale), a strip of ♭ / ✓ / ♯
//  lights, the string rail in a recess, a full-width Start / Stop key, and a
//  row of keys below it: instrument, A4 and settings. The instrument and A4
//  keys print their current value, so the settings read at a glance from
//  something that plainly presses.
//
//  It has no auto / reference modes: it always tunes to the nearest string,
//  and tapping a string plays that string's tone.
//
//  The art is laid out on a fixed board and scaled as one piece to the space
//  it gets, so the case keeps its proportions on every phone: 390 × 800
//  upright, 800 × 400 lying on its side (_Board.upright / _Board.sideways).
//  Both boards hold the same pieces in the same widget tree, so turning the
//  phone moves them and keeps their state (needle, string rail).

const double kDeviceWidth = 390;
const double kDeviceHeight = 800;

const double _inTuneCents = 15; // same threshold as the classic gauge

// How much of a raised key's side shows below its face.
const double _keyDepth = 4;

/// Where everything sits on the case, in board coordinates.
class _Board {
  final Size size;
  final Path Function() body;
  final Path Function() screen;

  /// The needle's pivot, the scale's radius and how far a cent turns it.
  final Offset pivot;
  final double radius;
  final double degPerCent;

  /// How far above the arc its 0 is printed.
  final double zeroLift;

  /// How much wider than tall the screen's glow is, on a wide screen.
  final double glowStretch;

  final Rect note;
  final double noteSize;
  final Rect lights;

  /// Gap between the lights and the printed ♭ / ♯ beside them.
  final double glyphGap;
  final Rect rail;
  final Rect start;

  /// The Start / Stop key's icon sits above its label, not beside it.
  final bool stackedStart;
  final Rect instrument;
  final Rect a4;
  final Rect settings;

  /// The settings key has room for its word beside the icon.
  final bool labelledSettings;

  /// Speaker grille and brand, where there is room for them.
  final Rect? grille;
  final double? brandTop;

  const _Board({
    required this.size,
    required this.body,
    required this.screen,
    required this.pivot,
    required this.radius,
    required this.degPerCent,
    required this.zeroLift,
    this.glowStretch = 1,
    required this.note,
    required this.noteSize,
    required this.lights,
    required this.glyphGap,
    required this.rail,
    required this.start,
    this.stackedStart = false,
    required this.instrument,
    required this.a4,
    required this.settings,
    this.labelledSettings = false,
    this.grille,
    this.brandTop,
  });

  // The keys end at y 668: clear of the floating snackbars that rise from
  // the bottom of the screen. The grille and brand sit under those.
  static const upright = _Board(
    size: Size(kDeviceWidth, kDeviceHeight),
    body: deviceBodyPath,
    screen: deviceScreenPath,
    pivot: Offset(195, 496),
    radius: 240,
    degPerCent: 0.68,
    zeroLift: 28,
    note: Rect.fromLTWH(30, 84, 330, 112),
    noteSize: 108,
    lights: Rect.fromLTWH(129, 365, 132, 28),
    glyphGap: 5,
    rail: Rect.fromLTWH(30, 406, 330, 126),
    start: Rect.fromLTWH(30, 542, 330, 70),
    instrument: Rect.fromLTWH(30, 620, 150, 48),
    a4: Rect.fromLTWH(190, 620, 98, 48),
    settings: Rect.fromLTWH(298, 620, 62, 48),
    grille: Rect.fromLTWH(30, 690, 330, 58),
    brandTop: 762,
  );

  // The note, the needle, the lights and the lit string share the board's
  // centre line, as upright. The keys that open settings sit on the left and
  // Start / Stop has the right side to itself, under the thumbs of two hands
  // holding the phone. The string rail runs along the bottom, so a floating
  // snackbar covers strings and never a key.
  static const sideways = _Board(
    size: Size(800, 400),
    body: _sidewaysBodyPath,
    screen: _sidewaysScreenPath,
    pivot: Offset(400, 507),
    radius: 364,
    degPerCent: 0.45,
    zeroLift: 23,
    glowStretch: 1.7,
    note: Rect.fromLTRB(232, 33, 568, 113),
    noteSize: 82,
    lights: Rect.fromLTRB(340, 226, 460, 252),
    glyphGap: 5,
    rail: Rect.fromLTRB(26, 264, 774, 388),
    start: Rect.fromLTRB(610, 54, 768, 248),
    stackedStart: true,
    instrument: Rect.fromLTRB(32, 54, 190, 114),
    a4: Rect.fromLTRB(32, 121, 190, 181),
    settings: Rect.fromLTRB(32, 188, 190, 248),
    labelledSettings: true,
  );

  /// The point [r] from the pivot in the direction of [cents].
  Offset at(double cents, double r) {
    final a = cents * degPerCent * pi / 180;
    return pivot + Offset(r * sin(a), -r * cos(a));
  }
}

class DeviceTuner extends StatelessWidget {
  final double? cents;
  final String? noteName;
  final int? octave;
  final bool isListening;
  final bool isStale;
  final HarpType? harp;
  final int leverStringCount;
  final int a4Hz;
  final List<HarpStringModel> strings;
  final HarpStringModel? activeString;

  /// Centre [activeString] on the rail when it changes (a detected string);
  /// false only nudges it into view (a string the user just tapped).
  final bool centreActiveString;
  final ValueChanged<HarpStringModel>? onStringTap;
  final VoidCallback? onListen;
  final VoidCallback? onSettings;
  final ValueChanged<SettingsSection>? onSettingsSection;

  /// Points at the instrument key: it takes over the Start key's halo while
  /// a note on screen says the instrument can be changed there.
  final bool highlightInstrument;

  /// Draw the case lying on its side, for a window wider than tall.
  final bool sideways;
  final TunerThemeData theme;

  const DeviceTuner({
    super.key,
    required this.cents,
    required this.noteName,
    this.octave,
    required this.isListening,
    required this.isStale,
    required this.harp,
    required this.leverStringCount,
    required this.a4Hz,
    required this.strings,
    required this.activeString,
    this.centreActiveString = true,
    this.onStringTap,
    this.onListen,
    this.onSettings,
    this.onSettingsSection,
    this.highlightInstrument = false,
    this.sideways = false,
    required this.theme,
  });

  @override
  Widget build(BuildContext context) {
    final b = sideways ? _Board.sideways : _Board.upright;
    final f = theme.device;
    final l10n = AppLocalizations.of(context)!;
    final hasHarp = harp != null;
    final hasSignal = cents != null;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final quick = reduceMotion ? Duration.zero : const Duration(milliseconds: 90);

    final c = cents?.round() ?? 0;
    final lit = hasSignal && !isStale;
    final isFlat = lit && c < -_inTuneCents;
    final isSharp = lit && c > _inTuneCents;
    final isInTune = lit && c.abs() <= _inTuneCents;

    // Caption and value of the instrument and A4 keys (the same words as
    // the classic layout's cards).
    final keyCaption = theme.sans(10, weight: FontWeight.w700)
        .copyWith(letterSpacing: 1.2, height: 1.1);
    final keyValue =
        theme.sans(18, weight: FontWeight.w700).copyWith(height: 1.1);

    // Points at the instrument key: the theme's accent, or on the light flat
    // themes the keys' own lettering colour (their accent is a green that
    // looks foreign around a pale key).
    final pointer = theme.isWood || theme.brightness == Brightness.dark
        ? theme.inTune
        : f.iconOff;

    final board = SizedBox.fromSize(
      size: b.size,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          // Case, screen and printed scale.
          Positioned.fill(
            child: RepaintBoundary(
              child: CustomPaint(
                painter: _CasePainter(
                  board: b,
                  finish: f,
                  unitLabel: l10n.deviceScaleUnit,
                  labelStyle: theme.sans(15, weight: FontWeight.w600, color: f.ink),
                  unitStyle: theme.sans(11, weight: FontWeight.w700, color: f.ink)
                      .copyWith(letterSpacing: 1.2),
                ),
              ),
            ),
          ),

          // Needle.
          Positioned.fill(
            child: TweenAnimationBuilder<double>(
              tween: Tween(end: (cents ?? 0).clamp(-55.0, 55.0)),
              duration: reduceMotion
                  ? Duration.zero
                  : const Duration(milliseconds: 220),
              curve: Curves.easeOutCubic,
              builder: (_, value, _) => CustomPaint(
                painter: _NeedlePainter(
                  board: b,
                  cents: value,
                  color: f.ink.withValues(alpha: hasSignal ? 1.0 : 0.25),
                ),
              ),
            ),
          ),

          // Note (no Hz readout: the note, needle and lights say it all).
          Positioned.fromRect(
            rect: b.note,
            child: Semantics(
              label: isStale ? l10n.gaugeStaleSemantics : null,
              child: AnimatedOpacity(
                opacity: isStale ? 0.4 : 1,
                duration: reduceMotion
                    ? Duration.zero
                    : const Duration(milliseconds: 200),
                child: hasSignal && noteName != null
                    ? _NoteReadout(
                        noteName: noteName!,
                        octave: octave,
                        style: theme.sans(b.noteSize,
                                weight: FontWeight.w500, color: f.ink)
                            .copyWith(height: 1.0, letterSpacing: -1),
                      )
                    : Center(
                        child: Text(
                          isListening
                              ? l10n.gaugeListeningMsg
                              : l10n.gaugeTapToBeginMsg,
                          textAlign: TextAlign.center,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: theme.sans(22,
                              weight: FontWeight.w600, color: f.ink),
                        ),
                      ),
              ),
            ),
          ),
          // ♭ / ✓ / ♯ lights.
          Positioned(
            left: b.lights.left - b.glyphGap - 20,
            top: b.lights.top + 2,
            width: 20,
            child: ExcludeSemantics(child: _SilkGlyph('♭', f.silk)),
          ),
          Positioned(
            left: b.lights.right + b.glyphGap,
            top: b.lights.top + 2,
            width: 20,
            child: ExcludeSemantics(child: _SilkGlyph('♯', f.silk)),
          ),
          Positioned.fromRect(
            rect: b.lights,
            child: Semantics(
              label: isFlat
                  ? l10n.pitchLightFlatLabel
                  : isSharp
                      ? l10n.pitchLightSharpLabel
                      : isInTune
                          ? l10n.pitchLightInTuneLabel
                          : null,
              liveRegion: true,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: f.bezel,
                  borderRadius: BorderRadius.circular(14),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x24FFFFFF),
                      offset: Offset(0, 1),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    _Led(on: isFlat, led: f.ledFlat, duration: quick),
                    _Led(on: isInTune, led: f.ledTune, duration: quick),
                    _Led(on: isSharp, led: f.ledSharp, duration: quick),
                  ],
                ),
              ),
            ),
          ),

          // String rail in its recess, or a second grille with no instrument.
          Positioned.fromRect(
            rect: b.rail,
            child: hasHarp
                ? _Recess(
                    finish: f,
                    child: Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: StringVisualizer(
                        strings: strings,
                        activeString: activeString,
                        onTap: onStringTap,
                        centreActive: centreActiveString,
                        theme: theme,
                      ),
                    ),
                  )
                : CustomPaint(painter: _GrillePainter(f)),
          ),

          // Keys: Start / Stop (full width, labelled, beckoning while idle),
          // then instrument, A4 and settings. All clear of the floating
          // snackbars that rise from the bottom of the screen.
          Positioned.fromRect(
            rect: b.start,
            child: _Beckon(
              active: !isListening && !reduceMotion && !highlightInstrument,
              finish: f,
              child: _DeviceKey(
                pressed: isListening,
                icon: isListening ? Icons.stop_rounded : Icons.mic_rounded,
                label: isListening ? l10n.tunerStopBtn : l10n.tunerStartBtn,
                showLabel: true,
                stacked: b.stackedStart,
                lit: true,
                labelStyle: theme.sans(22, weight: FontWeight.w700),
                finish: f,
                duration: quick,
                onTap: onListen,
              ),
            ),
          ),
          Positioned.fromRect(
            rect: b.instrument,
            child: _Beckon(
              active: highlightInstrument,
              color: pointer,
              still: reduceMotion,
              finish: f,
              child: _DeviceKey(
                pressed: false,
                accent: highlightInstrument ? pointer : null,
                label: l10n.settingsDisplayLabelInstrument,
                value: instrumentDisplayValue(l10n, harp, leverStringCount),
                labelStyle: keyCaption,
                valueStyle: keyValue,
                finish: f,
                duration: quick,
                onTap: onSettingsSection == null
                    ? null
                    : () => onSettingsSection!(SettingsSection.instrument),
              ),
            ),
          ),
          Positioned.fromRect(
            rect: b.a4,
            child: _DeviceKey(
              pressed: false,
              label: l10n.settingsDisplayLabelA4,
              // A frequency, never "A4 440", which reads like a note.
              value: l10n.deviceAnnA4(a4Hz),
              labelStyle: keyCaption,
              valueStyle: keyValue,
              finish: f,
              duration: quick,
              onTap: onSettingsSection == null
                  ? null
                  : () => onSettingsSection!(SettingsSection.a4),
            ),
          ),
          Positioned.fromRect(
            rect: b.settings,
            child: _DeviceKey(
              pressed: false,
              icon: Icons.settings_rounded,
              label: l10n.settingsTitle,
              showLabel: b.labelledSettings,
              labelStyle: keyValue,
              finish: f,
              duration: quick,
              onTap: onSettings,
            ),
          ),

          // Speaker grille, under where the floating snackbars rise.
          if (b.grille != null)
            Positioned.fromRect(
              rect: b.grille!,
              child: CustomPaint(painter: _GrillePainter(f)),
            ),

          // Brand.
          if (b.brandTop != null)
            Positioned(
              left: 0,
              right: 0,
              top: b.brandTop,
              child: ExcludeSemantics(
                child: Text(
                  l10n.deviceBrand,
                  textAlign: TextAlign.center,
                  style: theme.sans(12, weight: FontWeight.w700, color: f.silk)
                      .copyWith(letterSpacing: 3.5),
                ),
              ),
            ),
        ],
      ),
    );

    // The board is fixed art scaled as one piece, so its text doesn't take
    // the system text size on top of that scale (it would spill out of the
    // screen and keys).
    return MediaQuery.withNoTextScaling(
      child: Center(
        // Upright, the case is drawn at most at its own size; on its side it
        // fills the space it gets, on a tablet too.
        child: SizedBox(
          width: sideways ? double.infinity : null,
          height: sideways ? double.infinity : null,
          child: FittedBox(fit: BoxFit.contain, child: board),
        ),
      ),
    );
  }
}

// ── Pieces ────────────────────────────────────────────────────────────────────

class _NoteReadout extends StatelessWidget {
  final String noteName;
  final int? octave;
  final TextStyle style;

  const _NoteReadout({
    required this.noteName,
    required this.octave,
    required this.style,
  });

  // Harp names ("3A♭") and chromatic names ("A♭4"), as in the classic gauge.
  static final _noteRe = RegExp(r'^(\d*)([A-G])([♭♯])?(\d*)$');

  @override
  Widget build(BuildContext context) {
    final m = _noteRe.firstMatch(noteName);
    final letter = m?.group(2) ?? noteName;
    final acc = m?.group(3) ?? '';
    final trailing = m?.group(4) ?? '';
    final octaveText =
        trailing.isNotEmpty ? trailing : (octave?.toString() ?? '');
    // With no octave shown, screen readers hear the rail name ("3A♭").
    final register = m?.group(1) ?? '';
    final railName = octaveText.isEmpty && register.isNotEmpty
        ? '$register$letter$acc'
        : null;
    return Center(
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: NoteText(
          '$letter$acc',
          style: style,
          accidentalScale: 0.43,
          subscript: octaveText.isEmpty ? null : octaveText,
          subscriptScale: 0.36,
          semanticsLabel: railName,
        ),
      ),
    );
  }
}

class _SilkGlyph extends StatelessWidget {
  final String glyph;
  final Color color;
  const _SilkGlyph(this.glyph, this.color);

  @override
  Widget build(BuildContext context) => Text(
        glyph,
        textAlign: TextAlign.center,
        style: TextStyle(
          fontFamily: NoteText.fontFamily,
          fontSize: 20,
          height: 1.2,
          color: color,
        ),
      );
}

class _Led extends StatelessWidget {
  final bool on;
  final DeviceLed led;
  final Duration duration;

  const _Led({required this.on, required this.led, required this.duration});

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: duration,
      width: 14,
      height: 14,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          center: const Alignment(-0.3, -0.4),
          colors: on
              ? [Colors.white, led.bright, led.base]
              : [led.offHigh, led.offLow, const Color(0xFF0A0A0A)],
          stops: on ? const [0, 0.35, 1] : const [0, 0.6, 1],
        ),
        boxShadow: [
          BoxShadow(
            color: on ? led.glow : Colors.transparent,
            blurRadius: 10,
            spreadRadius: 3,
          ),
        ],
      ),
    );
  }
}

class _Recess extends StatelessWidget {
  final DeviceFinish finish;
  final Widget child;
  const _Recess({required this.finish, required this.child});

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(12);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: finish.recess,
        borderRadius: radius,
        boxShadow: [
          BoxShadow(
            color: finish.caseTop.withValues(alpha: 0.5),
            offset: const Offset(0, 1),
          ),
        ],
      ),
      position: DecorationPosition.background,
      child: ClipRRect(
        borderRadius: radius,
        child: DecoratedBox(
          // Inset shadow along the top edge.
          position: DecorationPosition.foreground,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [finish.recessShade, finish.recessShade.withAlpha(0)],
              stops: const [0, 0.1],
            ),
          ),
          child: child,
        ),
      ),
    );
  }
}

/// A hardware key. [lit] draws its icon (and [showLabel]'s label) in the
/// finish's lit colour even when up, so the main key reads as the one to press.
/// With a [value] (and no icon) the key prints [label] as a small caption
/// over the value: a setting's key that shows what it is set to.
class _DeviceKey extends StatelessWidget {
  final bool pressed;
  final IconData? icon;
  final String label;
  final String? value;
  final bool showLabel;

  /// Puts the icon above the label ([showLabel]'s), for a tall key.
  final bool stacked;
  final bool lit;

  /// Outlines the face in this colour: the key a note is pointing at.
  final Color? accent;
  final TextStyle? labelStyle;
  final TextStyle? valueStyle;
  final DeviceFinish finish;
  final Duration duration;
  final VoidCallback? onTap;

  const _DeviceKey({
    required this.pressed,
    this.icon,
    required this.label,
    this.value,
    this.showLabel = false,
    this.stacked = false,
    this.lit = false,
    this.accent,
    this.labelStyle,
    this.valueStyle,
    required this.finish,
    required this.duration,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(16);
    final glow = finish.iconOnGlow;
    final on = pressed || lit;
    final fg = pressed
        ? finish.iconOn
        : lit
            ? finish.iconLit
            : finish.iconOff;
    final shadows =
        on && glow != null ? [Shadow(color: glow, blurRadius: 6)] : null;
    final iconWidget = Icon(icon, size: 34, color: fg, shadows: shadows);
    final Widget face;
    if (value != null) {
      face = FittedBox(
        fit: BoxFit.scaleDown,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              maxLines: 1,
              style: (labelStyle ?? const TextStyle())
                  .copyWith(color: fg.withValues(alpha: 0.7)),
            ),
            const SizedBox(height: 1),
            Text(
              value!,
              maxLines: 1,
              style: (valueStyle ?? const TextStyle()).copyWith(color: fg),
            ),
          ],
        ),
      );
    } else if (showLabel) {
      final text = FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          label,
          maxLines: 1,
          style: (labelStyle ?? const TextStyle())
              .copyWith(color: fg, shadows: shadows),
        ),
      );
      face = stacked
          ? Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 52, color: fg, shadows: shadows),
                const SizedBox(height: 2),
                text,
              ],
            )
          : Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                iconWidget,
                const SizedBox(width: 10),
                Flexible(child: text),
              ],
            );
    } else {
      face = iconWidget;
    }
    return Semantics(
      button: true,
      label: value == null ? label : '$label, $value',
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Stack(
          children: [
            // The lip: the key's side, seen below the face. A pressed key
            // sinks with its lip (no dark band above the face) and sits
            // close to the case, so its shadow is short and faint.
            AnimatedPositioned(
              duration: duration,
              left: 0,
              right: 0,
              top: pressed ? _keyDepth - 1 : 0,
              bottom: 0,
              child: AnimatedContainer(
                duration: duration,
                decoration: BoxDecoration(
                  color: finish.keyLip,
                  borderRadius: radius,
                  boxShadow: [
                    BoxShadow(
                      color: pressed
                          ? const Color(0x26000000)
                          : const Color(0x4D000000),
                      blurRadius: pressed ? 4 : 8,
                      offset: Offset(0, pressed ? 1 : 4),
                    ),
                  ],
                ),
              ),
            ),
            AnimatedPositioned(
              duration: duration,
              left: 0,
              right: 0,
              top: pressed ? _keyDepth - 1 : 0,
              bottom: pressed ? 1 : _keyDepth,
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: radius,
                  gradient: pressed ? finish.keyDown : finish.keyUp,
                  border: Border(
                    // Up: a lit top edge. Down: a faint shade, the face
                    // just below the rim of its hole.
                    top: BorderSide(
                      color: pressed
                          ? Colors.black.withValues(alpha: 0.08)
                          : Colors.white.withValues(alpha: 0.35),
                    ),
                  ),
                ),
                foregroundDecoration: accent == null
                    ? null
                    : BoxDecoration(
                        borderRadius: radius,
                        border: Border.all(color: accent!, width: 2),
                      ),
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Center(child: face),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A slow breathing halo in the in-tune light's colour around [child] while
/// [active]: the idle Start key asks to be pressed without the user reading
/// the screen. Off (no halo) while listening or under reduced motion. The
/// instrument key borrows it while a note points there; [still] then holds
/// the halo steady for reduced motion.
class _Beckon extends StatefulWidget {
  final bool active;
  final bool still;

  /// The halo's colour; the in-tune light's by default.
  final Color? color;
  final DeviceFinish finish;
  final Widget child;

  const _Beckon({
    required this.active,
    this.still = false,
    this.color,
    required this.finish,
    required this.child,
  });

  @override
  State<_Beckon> createState() => _BeckonState();
}

class _BeckonState extends State<_Beckon> with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  );

  @override
  void initState() {
    super.initState();
    _sync();
  }

  @override
  void didUpdateWidget(_Beckon old) {
    super.didUpdateWidget(old);
    if (old.active != widget.active || old.still != widget.still) _sync();
  }

  void _sync() {
    if (widget.active && !widget.still) {
      _ctrl.repeat(reverse: true);
    } else {
      _ctrl
        ..stop()
        ..value = widget.active ? 1 : 0;
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final glow = widget.color?.withValues(alpha: 0.6) ??
        widget.finish.ledTune.glow;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        if (widget.active)
          Positioned.fill(
            bottom: _keyDepth,
            // Its own layer: the halo repaints every frame while idle; the
            // board around it must not.
            child: RepaintBoundary(
              child: IgnorePointer(
                child: AnimatedBuilder(
                  animation: _ctrl,
                  builder: (context, _) {
                    final t = Curves.easeInOut.transform(_ctrl.value);
                    return DecoratedBox(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(18),
                        boxShadow: [
                          BoxShadow(
                            color: glow.withValues(
                                alpha: glow.a * (0.35 + 0.65 * t)),
                            blurRadius: 10 + 12 * t,
                            spreadRadius: 1 + 5 * t,
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
        widget.child,
      ],
    );
  }
}

// ── Painters ──────────────────────────────────────────────────────────────────

/// The case outline: a moulded body whose top arches like a harp's neck.
Path deviceBodyPath() => Path()
  ..moveTo(10, 90)
  ..cubicTo(10, 56, 28, 38, 58, 34)
  ..quadraticBezierTo(195, 4, 332, 34)
  ..cubicTo(362, 38, 380, 56, 380, 90)
  ..lineTo(380, 776)
  ..quadraticBezierTo(380, 796, 360, 796)
  ..lineTo(30, 796)
  ..quadraticBezierTo(10, 796, 10, 776)
  ..close();

/// The screen window, following the case's arch.
Path deviceScreenPath() => Path()
  ..moveTo(30, 102)
  ..cubicTo(30, 78, 44, 68, 70, 65)
  ..quadraticBezierTo(195, 44, 320, 65)
  ..cubicTo(346, 68, 360, 78, 360, 102)
  ..lineTo(360, 336)
  ..quadraticBezierTo(360, 344, 352, 344)
  ..lineTo(38, 344)
  ..quadraticBezierTo(30, 344, 30, 336)
  ..close();

/// The case on its side: the same moulding, with a longer, flatter arch.
Path _sidewaysBodyPath() => Path()
  ..moveTo(6, 76)
  ..cubicTo(6, 46, 22, 32, 52, 29)
  ..quadraticBezierTo(400, 1, 748, 29)
  ..cubicTo(778, 32, 794, 46, 794, 76)
  ..lineTo(794, 376)
  ..quadraticBezierTo(794, 396, 774, 396)
  ..lineTo(26, 396)
  ..quadraticBezierTo(6, 396, 6, 376)
  ..close();

Path _sidewaysScreenPath() => Path()
  ..moveTo(212, 62)
  ..cubicTo(212, 44, 222, 37, 242, 34)
  ..quadraticBezierTo(400, 24, 558, 34)
  ..cubicTo(578, 37, 588, 44, 588, 62)
  ..lineTo(588, 204)
  ..quadraticBezierTo(588, 212, 580, 212)
  ..lineTo(220, 212)
  ..quadraticBezierTo(212, 212, 212, 204)
  ..close();

class _CasePainter extends CustomPainter {
  final _Board board;
  final DeviceFinish finish;
  final String unitLabel;
  final TextStyle labelStyle;
  final TextStyle unitStyle;

  _CasePainter({
    required this.board,
    required this.finish,
    required this.unitLabel,
    required this.labelStyle,
    required this.unitStyle,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final f = finish;
    final body = board.body();
    final screen = board.screen();
    final bounds = body.getBounds();
    final caseGradient = LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [f.caseTop, f.caseBottom],
    );

    // Drop shadow under the case.
    if (f.caseShadow.a > 0) {
      canvas.drawPath(
        body.shift(const Offset(0, 10)),
        Paint()
          ..color = f.caseShadow
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 11),
      );
    }

    // Body fill, with wood grain on the wood themes.
    canvas.save();
    canvas.clipPath(body);
    if (f.grain) {
      canvas.translate(bounds.left, bounds.top);
      WoodGrainPainter(gradient: caseGradient, dark: f.darkGrain)
          .paint(canvas, bounds.size);
    } else {
      canvas.drawRect(
          bounds, Paint()..shader = caseGradient.createShader(bounds));
    }
    canvas.restore();
    canvas.drawPath(
      body,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = f.caseStrokeWidth
        ..color = f.caseStroke,
    );

    // Bezel and backlit screen.
    canvas.drawPath(
      screen,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 16
        ..strokeJoin = StrokeJoin.round
        ..color = f.bezel,
    );
    final screenBounds = screen.getBounds();
    canvas.drawPath(
      screen,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(0, -0.16),
          radius: 0.75,
          colors: f.lcd,
          stops: const [0, 0.6, 1],
          transform: board.glowStretch == 1
              ? null
              : _Widen(board.glowStretch),
        ).createShader(screenBounds),
    );

    canvas.save();
    canvas.clipPath(screen);
    _paintScale(canvas);
    // Inner shade where the screen meets the bezel.
    canvas.drawPath(
      screen,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 6
        ..color = const Color(0x59000000)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3),
    );
    canvas.restore();
  }

  void _paintScale(Canvas canvas) {
    final ink = finish.ink;
    final r0 = board.radius;
    final arc = Rect.fromCircle(center: board.pivot, radius: r0);
    final sweep = 100 * board.degPerCent * pi / 180;
    final start = -pi / 2 - sweep / 2;
    canvas.drawArc(
      arc,
      start,
      sweep,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..color = ink,
    );
    // In-tune band, ±5 cents.
    final bandSweep = 10 * board.degPerCent * pi / 180;
    canvas.drawArc(
      Rect.fromCircle(center: board.pivot, radius: r0 - 6),
      -pi / 2 - bandSweep / 2,
      bandSweep,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.5
        ..color = ink.withValues(alpha: 0.55),
    );
    // Ticks: major every 10 cents, minor every 2.
    for (var c = -50; c <= 50; c += 2) {
      final major = c % 10 == 0;
      canvas.drawLine(
        board.at(c.toDouble(), r0),
        board.at(c.toDouble(), r0 + (major ? 12 : 6)),
        Paint()
          ..strokeWidth = major ? 1.6 : 0.9
          ..color = ink,
      );
    }
    // ▼ markers at the in-tune limits (±15 cents).
    for (final c in const [-15.0, 15.0]) {
      final m = board.at(c, r0 + 19);
      canvas.drawPath(
        Path()
          ..moveTo(m.dx - 4.5, m.dy - 4)
          ..lineTo(m.dx + 4.5, m.dy - 4)
          ..lineTo(m.dx, m.dy + 4)
          ..close(),
        Paint()..color = ink,
      );
    }
    final l = board.at(-50, r0 - 18);
    final r = board.at(50, r0 - 18);
    _text(canvas, '−50', labelStyle, Offset(l.dx + 6, l.dy + 2));
    _text(canvas, '+50', labelStyle, Offset(r.dx - 6, r.dy + 2));
    _text(canvas, unitLabel, unitStyle, Offset(r.dx - 6, r.dy + 16));
    _text(canvas, '0', labelStyle, board.pivot - Offset(0, r0 + board.zeroLift));
  }

  // Draws [s] centred on [center].
  void _text(Canvas canvas, String s, TextStyle style, Offset center) {
    final tp = TextPainter(
      text: TextSpan(text: s, style: style),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, center - Offset(tp.width / 2, tp.height / 2));
  }

  @override
  bool shouldRepaint(_CasePainter old) =>
      old.board != board ||
      old.finish != finish ||
      old.unitLabel != unitLabel ||
      old.labelStyle != labelStyle;
}

class _NeedlePainter extends CustomPainter {
  final _Board board;
  final double cents;
  final Color color;
  _NeedlePainter({
    required this.board,
    required this.cents,
    required this.color,
  });

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.clipPath(board.screen());
    canvas.drawLine(
      board.pivot,
      board.at(cents, board.radius + 6),
      Paint()
        ..strokeWidth = 2
        ..strokeCap = StrokeCap.round
        ..color = color,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_NeedlePainter old) =>
      old.board != board || old.cents != cents || old.color != color;
}

class _GrillePainter extends CustomPainter {
  final DeviceFinish finish;
  _GrillePainter(this.finish);

  @override
  void paint(Canvas canvas, Size size) {
    const pitch = 9.0;
    final hole = Paint()..color = finish.hole;
    final rim = Paint()..color = finish.holeHighlight;
    for (var y = 1 + pitch / 2; y + 3 <= size.height; y += pitch) {
      for (var x = 3 + pitch / 2; x + 3 <= size.width; x += pitch) {
        canvas.drawCircle(Offset(x, y), 2.9, rim);
        canvas.drawCircle(Offset(x, y), 2.2, hole);
      }
    }
  }

  @override
  bool shouldRepaint(_GrillePainter old) => old.finish != finish;
}

/// Widens a gradient sideways around its middle: a round glow would leave the
/// ends of a wide screen flat.
class _Widen extends GradientTransform {
  final double factor;
  const _Widen(this.factor);

  @override
  Matrix4 transform(Rect bounds, {TextDirection? textDirection}) =>
      Matrix4.identity()
        ..translateByDouble(bounds.center.dx, 0, 0, 1)
        ..scaleByDouble(factor, 1, 1, 1)
        ..translateByDouble(-bounds.center.dx, 0, 0, 1);
}
