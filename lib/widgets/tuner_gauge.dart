import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import '../l10n/app_localizations.dart';
import '../theme/app_theme.dart';
import 'note_text.dart';
import 'wood_surface.dart';

// Shared sweep constant — used by both layout (arcH) and painter (geometry)
const _kGaugeSweep = 1.4; // ~80° — flat meter look matching reference
// Horizontal margin so edge labels/ticks don't clip
const _kGaugeChordInset = 100.0;
// Cents window for "in tune" — used by needle color and section glow
const _kInTuneCents = 15.0;

class TunerGauge extends StatefulWidget {
  final double? cents;
  final String? noteName;

  /// Chromatic octave shown under the accidental for a harp string, when the
  /// user turned on Show scientific octave. Null to show no octave number
  /// (the default with a harp), or when the note name already ends in its
  /// chromatic octave (no instrument), or there is no note. A harp string
  /// shown without an octave is read out by its rail name ("3A♭").
  final int? octave;
  final bool isListening;
  final bool isStale;

  /// For a short card (a phone held sideways): the readout sits over the
  /// lower part of the arc's needle instead of in a row of its own below it.
  final bool compact;
  final TunerThemeData theme;

  const TunerGauge({
    super.key,
    this.cents,
    this.noteName,
    this.octave,
    required this.isListening,
    this.isStale = false,
    this.compact = false,
    required this.theme,
  });

  @override
  State<TunerGauge> createState() => _TunerGaugeState();
}

class _TunerGaugeState extends State<TunerGauge> with TickerProviderStateMixin {
  late AnimationController _pulseCtrl;
  late AnimationController _needleCtrl;

  static const _spring = SpringDescription(
    mass: 1.0,
    stiffness: 180.0,
    damping: 20.0, // ratio ≈ 0.74 — near-critically damped, minimal overshoot
  );

  // EMA smoothing for the spring target — reduces micro-wobble from noisy pitch
  static const _kSmoothAlpha = 0.3; // 0 = frozen, 1 = no smoothing
  double? _smoothedTarget;

  // Velocity tracking for smooth spring hand-offs (no abrupt momentum reset)
  double _needleVelocity = 0.0;
  double _prevNeedleValue = 0.0;
  double _prevListenTime = 0.0;

  @override
  void initState() {
    super.initState();
    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    )..repeat(reverse: true);

    // Wide bounds to allow spring overshoot beyond ±50 cents
    _needleCtrl = AnimationController(
      vsync: this,
      lowerBound: -100.0,
      upperBound: 100.0,
      value: 0.0,
    );
    _needleCtrl.addListener(() {
      final now = DateTime.now().microsecondsSinceEpoch / 1e6;
      final dt = now - _prevListenTime;
      if (dt > 0.001 && dt < 0.2) {
        _needleVelocity = (_needleCtrl.value - _prevNeedleValue) / dt;
      }
      _prevNeedleValue = _needleCtrl.value;
      _prevListenTime = now;
      setState(() {});
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final disable = MediaQuery.disableAnimationsOf(context);
    if (disable) {
      _pulseCtrl.stop();
      _pulseCtrl.value = 1.0; // full opacity when reduced motion
      _needleCtrl.stop();
      if (widget.cents != null) {
        _needleCtrl.value = widget.cents!.clamp(-50.0, 50.0);
      }
    } else if (!_pulseCtrl.isAnimating) {
      _pulseCtrl.repeat(reverse: true);
    }
  }

  @override
  void didUpdateWidget(TunerGauge old) {
    super.didUpdateWidget(old);
    if (MediaQuery.disableAnimationsOf(context)) {
      if (widget.cents != null) {
        _needleCtrl.value = widget.cents!.clamp(-50.0, 50.0);
      } else {
        _needleCtrl.value = 0.0;
      }
      return;
    }

    if (widget.cents != old.cents) {
      if (widget.cents != null) {
        final raw = widget.cents!.clamp(-50.0, 50.0);
        // EMA smoothing: dampens micro-wobble from noisy pitch input
        _smoothedTarget = (_smoothedTarget == null)
            ? raw
            : _kSmoothAlpha * raw + (1 - _kSmoothAlpha) * _smoothedTarget!;
        _needleCtrl.animateWith(
          SpringSimulation(
            _spring,
            _needleCtrl.value,
            _smoothedTarget!,
            _needleVelocity,
          ),
        );
      } else {
        // clearPitch fired (stop button) — spring needle back to center
        _smoothedTarget = null;
        _needleCtrl.animateWith(
          SpringSimulation(_spring, _needleCtrl.value, 0.0, _needleVelocity),
        );
      }
    }
  }

  @override
  void dispose() {
    _pulseCtrl.dispose();
    _needleCtrl.dispose();
    super.dispose();
  }

  Color get _stateColor {
    if (widget.cents == null) return widget.theme.textDim;
    final c = _needleCtrl.value;
    if (c.abs() <= _kInTuneCents) {
      return widget.theme.wood?.tuneGreen ?? widget.theme.inTune;
    }
    if (c > 0) return widget.theme.sharp;
    return widget.theme.flat;
  }

  @override
  Widget build(BuildContext context) {
    final hasSignal = widget.cents != null;
    final needlePos = _needleCtrl.value;
    // Show needle whenever signal present OR it's still animating back
    final showNeedle = hasSignal || needlePos.abs() > 1.0;
    // Use rounded cents (same as old PitchLightIndicator) to prevent flicker at ±15 boundary.
    final cRound = widget.cents?.round() ?? 0;
    final isInTune = hasSignal && cRound.abs() <= _kInTuneCents.toInt();
    final isFlat = hasSignal && cRound < -_kInTuneCents.toInt();
    final isSharp = hasSignal && cRound > _kInTuneCents.toInt();

    final animDur = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 300);

    final l10n = AppLocalizations.of(context)!;
    return Semantics(
      label: widget.isStale ? l10n.gaugeStaleSemantics : null,
      child: AnimatedOpacity(
        opacity: widget.isStale ? 0.40 : 1.0,
        duration: animDur,
        child: LayoutBuilder(
          builder: (ctx, constraints) {
            final maxH = constraints.maxHeight;
            final maxW = constraints.maxWidth;
            // Horizontal and vertical padding for the section background card.
            // Arc geometry is derived from the inner (padded) dimensions so the
            // arc and readout always fit inside the card without overflowing.
            const hPad = 12.0;
            const vPad = 8.0;
            final paintW = maxW - 2 * hPad;
            // Subtract vertical padding so arcH/readoutH are budgeted against the
            // space actually available inside the card, not the full LayoutBuilder height.
            // Keep clear of the card's frame (inner line at 7px), so the arc
            // labels never sit on it when height is tight.
            const frameClearance = 12.0;
            final availH = maxH - 2 * vPad - 2 * frameClearance;
            // r is fully width-derived so the arc always spans the content area.
            // arcH is independent — we only show the upper portion of the arc by
            // placing cy (the geometric pivot) below the canvas bottom in the painter.
            final r =
                (paintW - _kGaugeChordInset) / (2 * sin(_kGaugeSweep / 2));
            Widget arcPaint(
              double radius,
              double height, {
              double? needleTail,
            }) => AnimatedBuilder(
              animation: Listenable.merge([_pulseCtrl, _needleCtrl]),
              builder: (ctx, child) => CustomPaint(
                size: Size(paintW, height),
                painter: _ArcPainter(
                  radius: radius,
                  needleTail: needleTail,
                  needlePos: needlePos,
                  showNeedle: showNeedle,
                  stateColor: _stateColor,
                  isListening: widget.isListening,
                  hasSignal: hasSignal,
                  pulse: _pulseCtrl.value,
                  theme: widget.theme,
                ),
              ),
            );

            final readout = Stack(
              children: [
                Positioned.fill(
                  child: AnimatedOpacity(
                    opacity: hasSignal ? 0.0 : 1.0,
                    duration: const Duration(milliseconds: 200),
                    child: Align(
                      alignment: Alignment.center,
                      // FittedBox scales the idle readout down when the
                      // available readoutH is smaller than the content's
                      // intrinsic height (icon 48 + gap 16 + text ~28 = 92px).
                      // This prevents the overflow that occurs on small screens
                      // when a harp is selected and the gauge has limited space.
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: _IdleReadout(
                          isListening: widget.isListening,
                          pulse: _pulseCtrl,
                          theme: widget.theme,
                        ),
                      ),
                    ),
                  ),
                ),
                Positioned.fill(
                  child: AnimatedOpacity(
                    opacity: hasSignal ? 1.0 : 0.0,
                    duration: const Duration(milliseconds: 200),
                    child: Align(
                      alignment: Alignment.center,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: _SignalReadout(
                          noteName: widget.noteName ?? '—',
                          octave: widget.octave,
                          theme: widget.theme,
                          isInTune: isInTune,
                          isFlat: isFlat,
                          isSharp: isSharp,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            );

            if (widget.compact) {
              // The readout takes the place of the needle's lower half: the
              // needle ends where the note's circle begins, and the arc's ends
              // come down on both sides of it.
              final cardH = max(0.0, maxH - 2 * vPad);
              // A low card (a small phone) lifts the arc as far as its frame
              // allows and gives the readout what is left under the arc, so
              // the note never covers the scale.
              final arcTop = cardH < 150 ? 14.0 : 20.0;
              final arcLine = arcTop + 30;
              final compactReadoutH = max(
                0.0,
                min(cardH * 0.54, cardH - frameClearance - arcLine - 4),
              );
              final compactR = min(r, 300.0);
              final needleLength =
                  cardH - frameClearance - compactReadoutH + 6 - arcLine;
              return Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: hPad,
                  vertical: vPad,
                ),
                child: _GaugeCard(
                  theme: widget.theme,
                  animDur: animDur,
                  child: SizedBox(
                    height: cardH,
                    child: Stack(
                      children: [
                        Positioned(
                          left: 0,
                          right: 0,
                          top: arcTop,
                          bottom: 0,
                          child: arcPaint(
                            compactR,
                            cardH - arcTop,
                            needleTail: compactR - max(0.0, needleLength),
                          ),
                        ),
                        Positioned(
                          left: frameClearance,
                          right: frameClearance,
                          bottom: frameClearance,
                          height: compactReadoutH,
                          child: readout,
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }

            // Show from arc top down to just below the anchor/needle-tail dot.
            // anchor is at r*0.50 above cy; cy = r+30 → anchorY = r*0.50+30 from top.
            // Arc takes its natural size (r*0.50+64), capped at 65% of available
            // height so the readout below always gets room. Floor is 100px.
            // Using a proportional cap instead of a fixed 150px floor prevents
            // `clamp(lower, upper)` from throwing when maxH is small (e.g. reference
            // mode on iPhone SE where 150 > maxH*0.48 caused `Invalid arguments`).
            final double arcHMax = availH * 0.65 > 100.0
                ? availH * 0.65
                : 100.0;
            final double arcH = (r * 0.50 + 64).clamp(100.0, arcHMax);

            // Readout capped at 180px — accommodates in-tune circle + flanking bulbs.
            // The Column uses mainAxisSize.min so the gauge reports only
            // arcH + 16 + readoutH as its natural height, rather than
            // filling all Flexible space. Excess space falls below the button.
            final double readoutH = (availH - arcH - 16.0).clamp(0.0, 180.0);

            return Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: hPad,
                vertical: 8,
              ),
              child: _GaugeCard(
                theme: widget.theme,
                animDur: animDur,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    // ── Arc ─────────────────────────────────────────────────────
                    SizedBox(height: arcH, child: arcPaint(r, arcH)),

                    const SizedBox(height: 16),

                    // ── Readout (fixed height so mainAxisAlignment.center works) ─
                    SizedBox(height: readoutH, child: readout),
                  ],
                ),
              ), // _GaugeCard
            ); // Padding
          },
        ), // LayoutBuilder
      ), // AnimatedOpacity
    ); // Semantics
  }
}

// ── Gauge card ────────────────────────────────────────────────────────────────
// A framed card: 2px outer border, a 1px frame line inset 7px, and a drop
// shadow. Wood themes fill it with grain; flat themes with surfaceHi.

class _GaugeCard extends StatelessWidget {
  final TunerThemeData theme;
  final Duration animDur;
  final Widget child;

  const _GaugeCard({
    required this.theme,
    required this.animDur,
    required this.child,
  });

  static const _radius = BorderRadius.all(Radius.circular(28));
  static const _innerRadius = BorderRadius.all(Radius.circular(22));

  @override
  Widget build(BuildContext context) {
    final wood = theme.wood;
    final framed = DecoratedBox(
      position: DecorationPosition.foreground,
      decoration: BoxDecoration(
        borderRadius: _radius,
        border: Border.all(color: theme.gaugeBorder, width: 2),
      ),
      child: Stack(
        fit: StackFit.passthrough,
        children: [
          Positioned.fill(
            child: IgnorePointer(
              child: Padding(
                padding: const EdgeInsets.all(7),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: _innerRadius,
                    border: Border.all(color: theme.gaugeInnerLine, width: 1),
                  ),
                ),
              ),
            ),
          ),
          child,
        ],
      ),
    );
    return AnimatedContainer(
      duration: animDur,
      curve: Curves.easeOut,
      decoration: BoxDecoration(
        color: wood == null ? theme.surfaceHi : null,
        borderRadius: _radius,
        boxShadow: theme.gaugeShadow,
      ),
      child: wood == null
          ? framed
          : WoodSurface(
              gradient: woodGaugeGradient(wood),
              dark: wood.darkGrain,
              borderRadius: _radius,
              child: framed,
            ),
    );
  }
}

// ── Arc painter ───────────────────────────────────────────────────────────────

class _ArcPainter extends CustomPainter {
  final double radius;

  /// Where the needle ends, as a distance from the pivot. Null is halfway
  /// down, on the anchor dot, which a needle ending elsewhere goes without.
  final double? needleTail;
  final double needlePos;
  final bool showNeedle;
  final Color stateColor;
  final bool isListening;
  final bool hasSignal;
  final double pulse;
  final TunerThemeData theme;

  _ArcPainter({
    required this.radius,
    this.needleTail,
    required this.needlePos,
    required this.showNeedle,
    required this.stateColor,
    required this.isListening,
    required this.hasSignal,
    required this.pulse,
    required this.theme,
  });

  static const _sweep = _kGaugeSweep;
  static const _startAngle = pi + (pi - _sweep) / 2;

  double _centsToAngle(double c) => _startAngle + _sweep * ((c + 50) / 100);

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final r = radius;
    // Place the geometric pivot 30px below the arc top so labels (at r+28 above
    // cy) land at ~2px from the canvas top. cy may exceed size.height — the
    // lower portions simply don't draw within the visible SizedBox.
    final cy = r + 30.0;
    final arcRect = Rect.fromCircle(center: Offset(cx, cy), radius: r);

    // Needle tail depth — shared with center line and pivot dot placement
    final needleTailR = needleTail ?? r * 0.50;

    final wood = theme.wood;
    final tickColor = wood?.tick ?? theme.textPrimary;
    final labelColor = theme.textSecondary;

    // ── Track (the arc line) ──────────────────────────────────────────────
    canvas.drawArc(
      arcRect,
      _startAngle,
      _sweep,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = wood != null ? 2.5 : 1.5
        ..color = wood?.arc ?? tickColor,
    );

    // ── In-tune zone (thicker highlight on the arc) ──────────────────────
    final zoneStart = _centsToAngle(-15);
    final zoneSweep = _sweep * (30 / 100);
    canvas.drawArc(
      Rect.fromCircle(center: Offset(cx, cy), radius: r + 1),
      zoneStart,
      zoneSweep,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4
        ..strokeCap = StrokeCap.round
        ..color = wood?.zone ?? theme.inTune.withValues(alpha: 0.4),
    );

    // ── Ticks — OUTSIDE the arc (away from pivot), 3-tier density ────────
    // Every 1¢: short (4px), every 5¢: medium (9px), every 10¢: tall (16px)
    for (int c = -50; c <= 50; c += 1) {
      if (c == 0) continue; // 0 gets a special centerline
      final isMajor = c % 10 == 0;
      final isMedium = c % 5 == 0;
      final angle = _centsToAngle(c.toDouble());

      final double tickLen;
      final double tickWidth;
      final double tickAlpha;
      if (isMajor) {
        tickLen = 16;
        tickWidth = 1.6;
        tickAlpha = 0.9;
      } else if (isMedium) {
        tickLen = 9;
        tickWidth = 1.2;
        tickAlpha = 0.7;
      } else {
        tickLen = 4;
        tickWidth = 0.8;
        tickAlpha = 0.45;
      }

      // Ticks radiate outward: from the arc line (r) to r + tickLen
      final inner = r;
      final outer = r + tickLen;
      canvas.drawLine(
        Offset(cx + inner * cos(angle), cy + inner * sin(angle)),
        Offset(cx + outer * cos(angle), cy + outer * sin(angle)),
        Paint()
          ..color = tickColor.withValues(alpha: tickAlpha)
          ..strokeWidth = tickWidth
          ..style = PaintingStyle.stroke,
      );
    }

    // ── Center "0" reference line — matches needle span (tail → just above arc)
    final zeroAngle = _centsToAngle(0);
    canvas.drawLine(
      Offset(
        cx + needleTailR * cos(zeroAngle),
        cy + needleTailR * sin(zeroAngle),
      ),
      Offset(cx + (r + 16) * cos(zeroAngle), cy + (r + 16) * sin(zeroAngle)),
      Paint()
        ..color = tickColor.withValues(alpha: showNeedle ? 0.18 : 0.55)
        ..strokeWidth = 1.5
        ..style = PaintingStyle.stroke,
    );

    // ── In-tune triangles (▼ at ±15¢, above ticks, pointing toward arc) ─
    for (final c in [-15.0, 15.0]) {
      final a = _centsToAngle(c);
      final tipR = r + 16;
      final baseR = r + 24;
      final tipX = cx + tipR * cos(a);
      final tipY = cy + tipR * sin(a);
      // Perpendicular direction for the base width
      final perpX = -sin(a);
      final perpY = cos(a);
      final baseX = cx + baseR * cos(a);
      final baseY = cy + baseR * sin(a);
      final path = Path()
        ..moveTo(tipX, tipY) // tip (pointing toward arc)
        ..lineTo(baseX + perpX * 5, baseY + perpY * 5)
        ..lineTo(baseX - perpX * 5, baseY - perpY * 5)
        ..close();
      canvas.drawPath(
        path,
        Paint()
          ..color = wood?.gold ?? theme.inTune.withValues(alpha: 0.6)
          ..style = PaintingStyle.fill,
      );
    }

    // ── Scale labels (outside ticks) ─────────────────────────────────────
    _drawLabel(canvas, '−50', _centsToAngle(-47), cx, cy, r + 24, labelColor);
    _drawLabel(canvas, '0', _centsToAngle(0), cx, cy, r + 28, labelColor);
    _drawLabel(canvas, '+50', _centsToAngle(47), cx, cy, r + 24, labelColor);

    // ── Needle ────────────────────────────────────────────────────────────
    final angle = _centsToAngle(needlePos.clamp(-50.0, 50.0));
    final needleTip = r - 4; // tip just below the arc line
    // needleTailR defined above (r * 0.50) — shared with center line & pivot
    final tipNX = cx + needleTip * cos(angle);
    final tipNY = cy + needleTip * sin(angle);
    final tailNX = cx + needleTailR * cos(angle);
    final tailNY = cy + needleTailR * sin(angle);

    if (showNeedle) {
      // Soft halo
      canvas.drawLine(
        Offset(tailNX, tailNY),
        Offset(tipNX, tipNY),
        Paint()
          ..color = stateColor.withValues(alpha: 0.10 + pulse * 0.06)
          ..strokeWidth = 14
          ..strokeCap = StrokeCap.round
          ..style = PaintingStyle.stroke,
      );
      // Core
      canvas.drawLine(
        Offset(tailNX, tailNY),
        Offset(tipNX, tipNY),
        Paint()
          ..color = stateColor
          ..strokeWidth = 2.5
          ..strokeCap = StrokeCap.round
          ..style = PaintingStyle.stroke,
      );
    }

    if (needleTail != null) return;

    // Anchor dot — sits at the base of the center reference line / needle tail
    final anchorX = cx + needleTailR * cos(zeroAngle);
    final anchorY = cy + needleTailR * sin(zeroAngle);
    canvas.drawCircle(
      Offset(anchorX, anchorY),
      showNeedle ? 5.0 : 4.0,
      Paint()
        ..color = showNeedle ? stateColor : tickColor.withValues(alpha: 0.55)
        ..style = PaintingStyle.fill,
    );

    // Idle pulse ring — concentric with anchor dot
    if (isListening && !hasSignal) {
      canvas.drawCircle(
        Offset(anchorX, anchorY),
        12 + pulse * 7,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2
          ..color = tickColor.withValues(alpha: 0.12 + pulse * 0.15),
      );
    }
  }

  void _drawLabel(
    Canvas canvas,
    String text,
    double angle,
    double cx,
    double cy,
    double labelR,
    Color color,
  ) {
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: theme.sans(13, color: color),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    final lx = cx + labelR * cos(angle) - tp.width / 2;
    final ly = cy + labelR * sin(angle) - tp.height / 2;
    tp.paint(canvas, Offset(lx, ly));
  }

  @override
  bool shouldRepaint(_ArcPainter old) =>
      old.radius != radius ||
      old.needleTail != needleTail ||
      old.needlePos != needlePos ||
      old.showNeedle != showNeedle ||
      old.stateColor != stateColor ||
      old.isListening != isListening ||
      old.hasSignal != hasSignal ||
      old.pulse != pulse ||
      old.theme != theme;
}

// ── Idle readout ──────────────────────────────────────────────────────────────

class _IdleReadout extends StatelessWidget {
  final bool isListening;
  final Animation<double> pulse;
  final TunerThemeData theme;

  const _IdleReadout({
    required this.isListening,
    required this.pulse,
    required this.theme,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return AnimatedBuilder(
      animation: pulse,
      builder: (ctx, child) => Opacity(
        opacity: isListening ? (0.80 + pulse.value * 0.20) : 1.0,
        child: child,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            isListening ? Icons.graphic_eq_rounded : Icons.mic_none_rounded,
            size: 48,
            color: theme.textSecondary,
          ),
          const SizedBox(height: 16),
          Text(
            isListening ? l10n.gaugeListeningMsg : l10n.gaugeTapToBeginMsg,
            style: theme.sans(
              22,
              weight: FontWeight.w500,
              color: theme.textSecondary,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

// ── Signal readout ────────────────────────────────────────────────────────────
// Layout: [♭ bulb] — [Big note name (= in-tune indicator)] — [♯ bulb]

class _SignalReadout extends StatelessWidget {
  final String noteName;
  final int? octave;
  final TunerThemeData theme;
  final bool isInTune;
  final bool isFlat;
  final bool isSharp;

  const _SignalReadout({
    required this.noteName,
    this.octave,
    required this.theme,
    required this.isInTune,
    required this.isFlat,
    required this.isSharp,
  });

  // Matches both harp-convention format ("3A♭") and chromatic format ("A♭4").
  // group 1 = leading digits (harp register), group 2 = letter, group 3 = accidental,
  // group 4 = trailing digits (chromatic octave). Either group 1 or 4 may be non-empty,
  // or both may be empty for bare note names (e.g. "G" with no octave/register).
  static final _noteRe = RegExp(r'^(\d*)([A-G])([♭♯])?(\d*)$');

  // The note is set in Outfit Light 112 with a 48 px accidental, as in the
  // design prototype, and the octave number at 40 px in the accidental's
  // column.
  static const _letterWeight = FontWeight.w300;
  static const double _letterSize = 112;
  static const double _accidentalSize = 48;
  static const double _octaveSize = 40;

  @override
  Widget build(BuildContext context) {
    final match = _noteRe.firstMatch(noteName);
    final noteLetter = match?.group(2) ?? noteName;
    final noteAcc = match?.group(3) ?? '';
    // Octave: trailing digits of a no-instrument name ("A♭4"), else the
    // chromatic octave handed in for a harp string (none when it's off).
    final trailing = match?.group(4) ?? '';
    final octaveText =
        trailing.isNotEmpty ? trailing : (octave?.toString() ?? '');
    // A harp string shown without an octave ("A♭" for 3A♭) is read out as
    // the rail's name ("3A♭"), so screen-reader users still hear which
    // string it is.
    final register = match?.group(1) ?? '';
    final railName = octaveText.isEmpty && register.isNotEmpty
        ? '$register$noteLetter$noteAcc'
        : null;

    final isWood = theme.isWood;

    // On dark themes, textPrimary at 120px is too intense — use textSecondary.
    final Color baseNoteColor = theme.brightness == Brightness.dark
        ? theme.textSecondary
        : theme.textPrimary;
    final Color letterColor = !isInTune
        ? baseNoteColor
        : isWood
        ? WoodMaterials.tuneCircleText
        : Colors.white.withValues(alpha: 0.92);
    final l10n = AppLocalizations.of(context)!;
    final animDur = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 300);

    final inTuneGlow = [
      BoxShadow(
        color: theme.inTune.withValues(alpha: 0.45),
        blurRadius: 16,
        spreadRadius: 4,
      ),
      BoxShadow(
        color: theme.inTune.withValues(alpha: 0.22),
        blurRadius: 32,
        spreadRadius: 10,
      ),
    ];

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // ♭ bulb — left
          _InlineBulb(
            symbol: '♭',
            active: isFlat,
            color: theme.flat,
            size: 52,
            symbolSize: 22,
            theme: theme,
            animDuration: animDur,
            semanticsLabel: l10n.pitchLightFlatLabel,
          ),
          const SizedBox(width: 36),

          // Note name wrapped in animated in-tune circle. Wood themes use a
          // green enamel gradient. Neither variant has a border: animating one
          // out left a dark ring ghost as the circle faded.
          AnimatedContainer(
            duration: animDur,
            curve: Curves.easeOut,
            width: 160,
            height: 160,
            decoration: isWood
                ? BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: isInTune
                        ? WoodMaterials.tuneCircle
                        : WoodMaterials.tuneCircle.scale(0.0),
                    boxShadow: isInTune
                        ? WoodMaterials.tuneCircleGlow
                        : const [],
                  )
                : BoxDecoration(
                    shape: BoxShape.circle,
                    // alpha 0 → smooth transition without colour shift
                    color: isInTune
                        ? theme.inTune.withValues(alpha: 0.55)
                        : theme.inTune.withValues(alpha: 0.0),
                    boxShadow: isInTune ? inTuneGlow : [],
                  ),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              // Center alignment keeps all content corners equidistant from
              // the circle edge, preventing corner clipping on any device.
              alignment: Alignment.center,
              child: AnimatedDefaultTextStyle(
                duration: animDur,
                curve: Curves.easeOut,
                style: theme
                    .sans(
                      _letterSize,
                      weight: _letterWeight,
                      color: letterColor,
                    )
                    .copyWith(height: 1),
                child: NoteText(
                  '$noteLetter$noteAcc',
                  accidentalScale: _accidentalSize / _letterSize,
                  // Octave number, in the accidental's column.
                  subscript: octaveText,
                  subscriptScale: _octaveSize / _letterSize,
                  semanticsLabel: railName,
                ),
              ),
            ),
          ),

          const SizedBox(width: 36),
          // ♯ bulb — right
          _InlineBulb(
            symbol: '♯',
            active: isSharp,
            color: theme.sharp,
            size: 52,
            symbolSize: 22,
            theme: theme,
            animDuration: animDur,
            semanticsLabel: l10n.pitchLightSharpLabel,
          ),
        ],
      ),
    );
  }
}

// ── Inline pitch bulb (♭ / ♯) used inside the gauge readout ──────────────────

class _InlineBulb extends StatelessWidget {
  final String symbol;
  final bool active;
  final Color color;
  final double size;
  final double symbolSize;
  final TunerThemeData theme;
  final Duration animDuration;
  final String semanticsLabel;

  const _InlineBulb({
    required this.symbol,
    required this.active,
    required this.color,
    required this.size,
    required this.symbolSize,
    required this.theme,
    required this.animDuration,
    required this.semanticsLabel,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: semanticsLabel,
      value: active ? 'active' : 'inactive',
      child: AnimatedContainer(
        duration: animDuration,
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: active ? color : Colors.transparent,
          // null border when active — Border.all(width:0) can render a hairline on some canvases
          border: active
              ? null
              : Border.all(
                  color: (theme.wood?.gold ?? theme.surfaceRim).withValues(
                    alpha: 0.6,
                  ),
                  width: 1.5,
                ),
          boxShadow: active
              ? [
                  BoxShadow(
                    color: color.withValues(alpha: 0.55),
                    blurRadius: 8,
                    spreadRadius: 1,
                  ),
                  BoxShadow(
                    color: color.withValues(alpha: 0.28),
                    blurRadius: 18,
                    spreadRadius: 5,
                  ),
                ]
              : [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.12),
                    blurRadius: 3,
                    spreadRadius: 0,
                    offset: const Offset(0, 1),
                  ),
                ],
        ),
        child: Center(
          child: AnimatedDefaultTextStyle(
            duration: animDuration,
            style: theme.sans(
              symbolSize,
              weight: FontWeight.w700,
              color: active
                  ? Colors.white.withValues(alpha: 0.95)
                  : theme.textSecondary,
            ),
            child: Text(symbol),
          ),
        ),
      ), // AnimatedContainer
    ); // Semantics
  }
}
