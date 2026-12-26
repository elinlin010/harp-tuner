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
//  The art is laid out on a fixed 390 × 800 board and scaled as one piece to
//  the space it gets, so the case keeps its proportions on every phone.

const double kDeviceWidth = 390;
const double kDeviceHeight = 800;

// Needle scale geometry (board coordinates).
const double _cx = 195;
const double _cy = 496;
const double _r = 240;
const double _degPerCent = 0.68;
const double _inTuneCents = 15; // same threshold as the classic gauge

// How much of a raised key's side shows below its face.
const double _keyDepth = 4;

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
    required this.theme,
  });

  @override
  Widget build(BuildContext context) {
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

    final board = SizedBox(
      width: kDeviceWidth,
      height: kDeviceHeight,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          // Case, screen and printed scale.
          Positioned.fill(
            child: RepaintBoundary(
              child: CustomPaint(
                painter: _CasePainter(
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
                  cents: value,
                  color: f.ink.withValues(alpha: hasSignal ? 1.0 : 0.25),
                ),
              ),
            ),
          ),

          // Note (no Hz readout: the note, needle and lights say it all).
          Positioned(
            left: 30,
            width: 330,
            top: 84,
            height: 112,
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
                        style: theme.sans(108,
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
            left: 104,
            top: 367,
            width: 20,
            child: ExcludeSemantics(child: _SilkGlyph('♭', f.silk)),
          ),
          Positioned(
            left: 266,
            top: 367,
            width: 20,
            child: ExcludeSemantics(child: _SilkGlyph('♯', f.silk)),
          ),
          Positioned(
            left: 129,
            top: 365,
            width: 132,
            height: 28,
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
          Positioned(
            left: 30,
            top: 406,
            width: 330,
            height: 126,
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
          Positioned(
            left: 30,
            top: 542,
            width: 330,
            height: 70,
            child: _Beckon(
              active: !isListening && !reduceMotion && !highlightInstrument,
              finish: f,
              child: _DeviceKey(
                pressed: isListening,
                icon: isListening ? Icons.stop_rounded : Icons.mic_rounded,
                label: isListening ? l10n.tunerStopBtn : l10n.tunerStartBtn,
                showLabel: true,
                lit: true,
                labelStyle: theme.sans(22, weight: FontWeight.w700),
                finish: f,
                duration: quick,
                onTap: onListen,
              ),
            ),
          ),
          Positioned(
            left: 30,
            top: 620,
            width: 150,
            height: 48,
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
          Positioned(
            left: 190,
            top: 620,
            width: 98,
            height: 48,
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
          Positioned(
            left: 298,
            top: 620,
            width: 62,
            height: 48,
            child: _DeviceKey(
              pressed: false,
              icon: Icons.settings_rounded,
              label: l10n.settingsTitle,
              finish: f,
              duration: quick,
              onTap: onSettings,
            ),
          ),

          // Speaker grille, under where the floating snackbars rise.
          Positioned(
            left: 30,
            top: 690,
            width: 330,
            height: 58,
            child: CustomPaint(painter: _GrillePainter(f)),
          ),

          // Brand.
          Positioned(
            left: 0,
            right: 0,
            top: 762,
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
        child: FittedBox(fit: BoxFit.contain, child: board),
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
      face = Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          iconWidget,
          const SizedBox(width: 10),
          Flexible(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                label,
                maxLines: 1,
                style: (labelStyle ?? const TextStyle())
                    .copyWith(color: fg, shadows: shadows),
              ),
            ),
          ),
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

Offset _pt(double cents, double r) {
  final a = cents * _degPerCent * pi / 180;
  return Offset(_cx + r * sin(a), _cy - r * cos(a));
}

class _CasePainter extends CustomPainter {
  final DeviceFinish finish;
  final String unitLabel;
  final TextStyle labelStyle;
  final TextStyle unitStyle;

  _CasePainter({
    required this.finish,
    required this.unitLabel,
    required this.labelStyle,
    required this.unitStyle,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final f = finish;
    final body = deviceBodyPath();
    final screen = deviceScreenPath();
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
    final arc = Rect.fromCircle(center: const Offset(_cx, _cy), radius: _r);
    final sweep = 100 * _degPerCent * pi / 180;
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
    final bandSweep = 10 * _degPerCent * pi / 180;
    canvas.drawArc(
      Rect.fromCircle(center: const Offset(_cx, _cy), radius: _r - 6),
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
        _pt(c.toDouble(), _r),
        _pt(c.toDouble(), _r + (major ? 12 : 6)),
        Paint()
          ..strokeWidth = major ? 1.6 : 0.9
          ..color = ink,
      );
    }
    // ▼ markers at the in-tune limits (±15 cents).
    for (final c in const [-15.0, 15.0]) {
      final m = _pt(c, _r + 19);
      canvas.drawPath(
        Path()
          ..moveTo(m.dx - 4.5, m.dy - 4)
          ..lineTo(m.dx + 4.5, m.dy - 4)
          ..lineTo(m.dx, m.dy + 4)
          ..close(),
        Paint()..color = ink,
      );
    }
    final l = _pt(-50, _r - 18);
    final r = _pt(50, _r - 18);
    _text(canvas, '−50', labelStyle, Offset(l.dx + 6, l.dy + 2));
    _text(canvas, '+50', labelStyle, Offset(r.dx - 6, r.dy + 2));
    _text(canvas, unitLabel, unitStyle, Offset(r.dx - 6, r.dy + 16));
    _text(canvas, '0', labelStyle, const Offset(_cx, _cy - _r - 28));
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
      old.finish != finish ||
      old.unitLabel != unitLabel ||
      old.labelStyle != labelStyle;
}

class _NeedlePainter extends CustomPainter {
  final double cents;
  final Color color;
  _NeedlePainter({required this.cents, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.clipPath(deviceScreenPath());
    canvas.drawLine(
      const Offset(_cx, _cy),
      _pt(cents, _r + 6),
      Paint()
        ..strokeWidth = 2
        ..strokeCap = StrokeCap.round
        ..color = color,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_NeedlePainter old) =>
      old.cents != cents || old.color != color;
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
