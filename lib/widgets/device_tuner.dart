import 'dart:math';

import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';
import '../models/harp_string_model.dart';
import '../models/harp_type.dart';
import '../providers/tuner_provider.dart';
import '../theme/app_theme.dart';
import '../theme/device_finish.dart';
import 'note_text.dart';
import 'settings_display.dart';
import 'string_visualizer.dart';
import 'wood_surface.dart';

// ── Device layout ─────────────────────────────────────────────────────────────
//  Harpie drawn as a handheld tuner (design mockup v2/v2.5): one moulded case
//  holding a backlit screen (annunciators, note, Hz, needle scale), a strip of
//  ♭ / ✓ / ♯ lights, the string rail in a recess, two big keys (listen and
//  reference), a speaker grille and a settings knob.
//
//  The art is laid out on a fixed 390 × 800 board and scaled as one piece to
//  the space it gets, so the case keeps its proportions on every phone.

const double kDeviceWidth = 390;
const double kDeviceHeight = 800;

// Needle scale geometry (board coordinates).
const double _cx = 195;
const double _cy = 526;
const double _r = 240;
const double _degPerCent = 0.68;
const double _inTuneCents = 15; // same threshold as the classic gauge

class DeviceTuner extends StatelessWidget {
  final double? cents;
  final String? noteName;
  final int? octave;
  final double? detectedHz;
  final bool isListening;
  final bool isStale;
  final TunerMode mode;
  final HarpType? harp;
  final int leverStringCount;
  final int a4Hz;
  final List<HarpStringModel> strings;
  final HarpStringModel? activeString;
  final ValueChanged<HarpStringModel>? onStringTap;
  final VoidCallback? onListen;
  final VoidCallback? onToggleReference;
  final VoidCallback? onSettings;
  final ValueChanged<SettingsSection>? onSettingsSection;
  final TunerThemeData theme;

  const DeviceTuner({
    super.key,
    required this.cents,
    required this.noteName,
    this.octave,
    required this.detectedHz,
    required this.isListening,
    required this.isStale,
    required this.mode,
    required this.harp,
    required this.leverStringCount,
    required this.a4Hz,
    required this.strings,
    required this.activeString,
    this.onStringTap,
    this.onListen,
    this.onToggleReference,
    this.onSettings,
    this.onSettingsSection,
    required this.theme,
  });

  @override
  Widget build(BuildContext context) {
    final f = theme.device;
    final l10n = AppLocalizations.of(context)!;
    final hasHarp = harp != null;
    final hasSignal = cents != null;
    final isReference = mode == TunerMode.reference;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final quick = reduceMotion ? Duration.zero : const Duration(milliseconds: 90);

    final c = cents?.round() ?? 0;
    final lit = hasSignal && !isStale;
    final isFlat = lit && c < -_inTuneCents;
    final isSharp = lit && c > _inTuneCents;
    final isInTune = lit && c.abs() <= _inTuneCents;

    final harpLabel = switch (harp) {
      HarpType.leverHarp => l10n.deviceAnnLever(leverStringCount),
      HarpType.pedalHarp => l10n.deviceAnnPedal,
      null => l10n.deviceAnnChromatic,
    };

    final ann = theme.sans(10.5, weight: FontWeight.w600, color: f.ink)
        .copyWith(letterSpacing: 1.4, height: 1.0);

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
                  labelStyle: theme.sans(12, weight: FontWeight.w500, color: f.ink),
                  unitStyle: theme.sans(8.5, weight: FontWeight.w600, color: f.ink)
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

          // Annunciators: mode, instrument, A4.
          Positioned(
            left: 50,
            top: 86,
            height: 30,
            child: ExcludeSemantics(
              child: Row(
                children: [
                  Opacity(
                    opacity: isReference ? 0.16 : 1,
                    child: Text(l10n.deviceAnnAuto, style: ann),
                  ),
                  if (hasHarp) ...[
                    const SizedBox(width: 8),
                    Opacity(
                      opacity: isReference ? 1 : 0.16,
                      child: Text(l10n.deviceAnnRef, style: ann),
                    ),
                  ],
                ],
              ),
            ),
          ),
          Positioned(
            left: 135,
            width: 120,
            top: 76,
            height: 40,
            child: _Annunciator(
              label: harpLabel,
              semanticsLabel: l10n.settingsInstrumentLabel,
              style: ann,
              onTap: onSettingsSection == null
                  ? null
                  : () => onSettingsSection!(SettingsSection.instrument),
            ),
          ),
          Positioned(
            right: 40,
            width: 90,
            top: 76,
            height: 40,
            child: _Annunciator(
              label: l10n.deviceAnnA4(a4Hz),
              semanticsLabel: l10n.settingsA4CalibLabel,
              style: ann,
              alignment: Alignment.centerRight,
              onTap: onSettingsSection == null
                  ? null
                  : () => onSettingsSection!(SettingsSection.a4),
            ),
          ),

          // Note and frequency.
          Positioned(
            left: 30,
            width: 330,
            top: 112,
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
                              ? (isReference && activeString == null
                                  ? l10n.referenceTapHint
                                  : l10n.gaugeListeningMsg)
                              : l10n.deviceIdleMsg,
                          textAlign: TextAlign.center,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: theme.sans(20,
                              weight: FontWeight.w500, color: f.ink),
                        ),
                      ),
              ),
            ),
          ),
          if (hasSignal && detectedHz != null)
            Positioned(
              left: 30,
              width: 330,
              top: 222,
              child: Opacity(
                opacity: isStale ? 0.4 : 1,
                child: Text(
                  l10n.deviceHz(detectedHz!.toStringAsFixed(1)),
                  textAlign: TextAlign.center,
                  style: theme.sans(20, weight: FontWeight.w500, color: f.ink),
                ),
              ),
            ),

          // ♭ / ✓ / ♯ lights.
          Positioned(
            left: 104,
            top: 397,
            width: 20,
            child: ExcludeSemantics(child: _SilkGlyph('♭', f.silk)),
          ),
          Positioned(
            left: 266,
            top: 397,
            width: 20,
            child: ExcludeSemantics(child: _SilkGlyph('♯', f.silk)),
          ),
          Positioned(
            left: 129,
            top: 395,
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
            top: 446,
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
                        onTap: isReference ? onStringTap : null,
                        theme: theme,
                      ),
                    ),
                  )
                : CustomPaint(painter: _GrillePainter(f)),
          ),

          // Keys.
          Positioned(
            left: 30,
            top: 586,
            width: hasHarp ? 156 : 330,
            height: 80,
            child: _DeviceKey(
              pressed: isListening,
              icon: isListening ? Icons.mic_rounded : Icons.mic_none_rounded,
              label: isListening ? l10n.tunerStopBtn : l10n.tunerStartBtn,
              finish: f,
              duration: quick,
              onTap: onListen,
            ),
          ),
          if (hasHarp)
            Positioned(
              left: 204,
              top: 586,
              width: 156,
              height: 80,
              child: _DeviceKey(
                pressed: isReference,
                icon: Icons.volume_up_rounded,
                label: l10n.deviceReferenceKey,
                toggled: isReference,
                finish: f,
                duration: quick,
                onTap: onToggleReference,
              ),
            ),

          // Speaker grille.
          Positioned(
            left: 30,
            top: 686,
            width: 330,
            height: 50,
            child: CustomPaint(painter: _GrillePainter(f)),
          ),

          // Brand and settings knob.
          Positioned(
            left: 34,
            top: 756,
            child: ExcludeSemantics(
              child: Text(
                l10n.deviceBrand,
                style: theme.sans(12, weight: FontWeight.w700, color: f.silk)
                    .copyWith(letterSpacing: 3.5),
              ),
            ),
          ),
          Positioned(
            left: 308,
            top: 736,
            width: 54,
            height: 54,
            child: Semantics(
              button: true,
              label: l10n.settingsTitle,
              excludeSemantics: true,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: onSettings,
                child: Center(
                  child: Container(
                    width: 46,
                    height: 46,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: f.knob,
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x59000000),
                          blurRadius: 6,
                          offset: Offset(0, 3),
                        ),
                      ],
                    ),
                    child: Icon(Icons.settings_rounded,
                        size: 22, color: f.knobIcon),
                  ),
                ),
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

class _Annunciator extends StatelessWidget {
  final String label;
  final String semanticsLabel;
  final TextStyle style;
  final Alignment alignment;
  final VoidCallback? onTap;

  const _Annunciator({
    required this.label,
    required this.semanticsLabel,
    required this.style,
    this.alignment = Alignment.center,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: onTap != null,
      label: '$semanticsLabel: $label',
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Align(
          alignment: Alignment(alignment.x, 0.5),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(label, maxLines: 1, style: style),
          ),
        ),
      ),
    );
  }
}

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

class _DeviceKey extends StatelessWidget {
  final bool pressed;
  final bool? toggled;
  final IconData icon;
  final String label;
  final DeviceFinish finish;
  final Duration duration;
  final VoidCallback? onTap;

  const _DeviceKey({
    required this.pressed,
    this.toggled,
    required this.icon,
    required this.label,
    required this.finish,
    required this.duration,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(16);
    final glow = finish.iconOnGlow;
    return Semantics(
      button: true,
      toggled: toggled,
      label: label,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Stack(
          children: [
            // The lip: the key's side, seen below an unpressed face.
            Positioned.fill(
              child: AnimatedContainer(
                duration: duration,
                decoration: BoxDecoration(
                  color: finish.keyLip,
                  borderRadius: radius,
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0x73000000),
                      blurRadius: pressed ? 12 : 14,
                      offset: Offset(0, pressed ? 6 : 8),
                    ),
                  ],
                ),
              ),
            ),
            AnimatedPositioned(
              duration: duration,
              left: 0,
              right: 0,
              top: pressed ? 6 : 0,
              bottom: pressed ? 0 : 9,
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: radius,
                  gradient: pressed ? finish.keyDown : finish.keyUp,
                  border: Border(
                    top: BorderSide(
                      color: Colors.white
                          .withValues(alpha: pressed ? 0.0 : 0.35),
                    ),
                  ),
                ),
                child: Center(
                  child: Icon(
                    icon,
                    size: 34,
                    color: pressed ? finish.iconOn : finish.iconOff,
                    shadows: pressed && glow != null
                        ? [Shadow(color: glow, blurRadius: 6)]
                        : null,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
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
  ..lineTo(360, 366)
  ..quadraticBezierTo(360, 374, 352, 374)
  ..lineTo(38, 374)
  ..quadraticBezierTo(30, 374, 30, 366)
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
