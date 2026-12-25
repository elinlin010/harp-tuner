import 'package:flutter/material.dart';

import '../models/harp_type.dart';
import '../theme/app_theme.dart';

/// A small drawing of an instrument, for telling the choices apart at a
/// glance: a lever harp (levers under the neck, a bowed pillar), a pedal harp
/// (a crowned column with pedals at its foot), or, for no harp, a violin and a
/// flute. In the theme's own wood (light maple on dark themes) and string
/// colours. It shows fewer strings than the real harp has. Decorative: no
/// semantics.
class InstrumentPicture extends StatelessWidget {
  final HarpType? harp;
  final TunerThemeData theme;
  final double height;

  const InstrumentPicture({
    super.key,
    required this.harp,
    required this.theme,
    required this.height,
  });

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: CustomPaint(
      size: Size(
        height * _InstrumentPainter.width / _InstrumentPainter.height,
        height,
      ),
      painter: _InstrumentPainter(harp, theme),
    ),
  );
}

/// Drawn on a 104 × 150 board, scaled to the widget.
class _InstrumentPainter extends CustomPainter {
  static const width = 104.0;
  static const height = 150.0;

  final HarpType? harp;
  final TunerThemeData theme;

  const _InstrumentPainter(this.harp, this.theme);

  @override
  void paint(Canvas canvas, Size size) {
    final k = size.height / height;
    canvas.scale(k);
    switch (harp) {
      case HarpType.leverHarp:
        _paintLever(canvas, _edge(k));
      case HarpType.pedalHarp:
        _paintPedal(canvas, _edge(k));
      case null:
        _paintOther(canvas, _edge(k));
    }
  }

  // The wood. A dark theme's own neck is as dark as the card behind it, and
  // needs a pale outline that turns the picture into a photo negative, so
  // there the instruments are light maple.
  TunerThemeData get _wood =>
      theme.brightness == Brightness.dark ? TunerThemes.maple : theme;

  // Outline: about 1.4 px on screen at any size.
  Paint _edge(double k) => Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1.4 / k
    ..strokeJoin = StrokeJoin.round
    ..color = Color.lerp(_wood.neck.colors.last, Colors.black, 0.45)!;

  /// A wooden part: the neck rail's gradient with an outline.
  void _part(Canvas canvas, Path path, Paint edge) {
    final colors = _wood.neck.colors;
    canvas.drawPath(
      path,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [colors.first, colors.last],
        ).createShader(path.getBounds()),
    );
    canvas.drawPath(path, edge);
  }

  void _block(
    Canvas canvas,
    Paint edge,
    double l,
    double t,
    double r,
    double b,
    double radius,
  ) => _part(
    canvas,
    Path()..addRRect(RRect.fromLTRBR(l, t, r, b, Radius.circular(radius))),
    edge,
  );

  /// [count] strings from the neck's lower edge straight down to the
  /// soundboard, the longest beside the pillar, C and F in their colours.
  void _strings(
    Canvas canvas, {
    required int count,
    required Path neckEdge,
    required Offset boardLow,
    required Offset boardHigh,
    required bool levers,
  }) {
    final metric = neckEdge.computeMetrics().first;
    double neckY(double x) {
      var lo = 0.0, hi = metric.length;
      for (var i = 0; i < 16; i++) {
        final mid = (lo + hi) / 2;
        if (metric.getTangentForOffset(mid)!.position.dx < x) {
          lo = mid;
        } else {
          hi = mid;
        }
      }
      return metric.getTangentForOffset(lo)!.position.dy;
    }

    final slope = (boardHigh.dy - boardLow.dy) / (boardHigh.dx - boardLow.dx);
    final first = boardLow.dx + 3.5;
    final last = boardHigh.dx - 5;
    for (var i = 0; i < count; i++) {
      final x = first + (last - first) * i / (count - 1);
      final top = neckY(x);
      canvas.drawLine(
        Offset(x, top - 1),
        Offset(x, boardLow.dy + (x - boardLow.dx) * slope + 1),
        Paint()
          ..strokeWidth = 1
          ..color = switch (i % 7) {
            2 => theme.stringC,
            5 => theme.stringF,
            _ => theme.stringNatural,
          },
      );
      if (levers) {
        canvas.drawLine(
          Offset(x - 1, top + 4.9),
          Offset(x + 1.3, top + 3.3),
          Paint()
            ..strokeWidth = 1.5
            ..strokeCap = StrokeCap.round
            ..color = theme.textPrimary.withValues(alpha: 0.8),
        );
      }
    }
  }

  void _paintLever(Canvas canvas, Paint edge) {
    _strings(
      canvas,
      count: 12,
      neckEdge: Path()
        ..moveTo(16, 30)
        ..cubicTo(38, 18, 52, 58, 84, 47),
      boardLow: const Offset(24, 136),
      boardHigh: const Offset(80, 50),
      levers: true,
    );
    // Soundbox, neck, pillar, base and feet.
    _part(
      canvas,
      Path()
        ..moveTo(24, 139)
        ..lineTo(82, 48)
        ..lineTo(88, 42)
        ..lineTo(91, 54)
        ..lineTo(50, 139)
        ..close(),
      edge,
    );
    _part(
      canvas,
      Path()
        ..moveTo(12, 32)
        ..cubicTo(36, 18, 52, 58, 84, 47)
        ..lineTo(90, 52)
        ..quadraticBezierTo(94, 45, 88, 38)
        ..cubicTo(60, 46, 40, 4, 11, 20)
        ..quadraticBezierTo(7, 26, 12, 32)
        ..close(),
      edge,
    );
    _part(
      canvas,
      Path()
        ..moveTo(10, 28)
        ..quadraticBezierTo(8, 90, 17, 140)
        ..lineTo(25, 140)
        ..quadraticBezierTo(16, 90, 18, 28)
        ..close(),
      edge,
    );
    _block(canvas, edge, 14, 137, 54, 143, 3);
    _block(canvas, edge, 18, 143, 24, 147, 1.5);
    _block(canvas, edge, 44, 143, 50, 147, 1.5);
  }

  void _paintPedal(Canvas canvas, Paint edge) {
    _strings(
      canvas,
      count: 15,
      neckEdge: Path()
        ..moveTo(18, 24)
        ..cubicTo(40, 8, 54, 62, 88, 42),
      boardLow: const Offset(24, 134),
      boardHigh: const Offset(84, 44),
      levers: false,
    );
    // Soundbox and neck.
    _part(
      canvas,
      Path()
        ..moveTo(24, 137)
        ..lineTo(86, 42)
        ..lineTo(92, 36)
        ..lineTo(97, 49)
        ..lineTo(58, 137)
        ..close(),
      edge,
    );
    _part(
      canvas,
      Path()
        ..moveTo(16, 25)
        ..cubicTo(40, 8, 54, 62, 88, 42)
        ..lineTo(95, 48)
        ..quadraticBezierTo(99, 40, 93, 33)
        ..cubicTo(62, 50, 46, -10, 16, 12)
        ..close(),
      edge,
    );
    // Fluted column with its crown and foot.
    _block(canvas, edge, 14.5, 16, 22.5, 136, 1);
    for (final x in const [17.2, 19.8]) {
      canvas.drawLine(
        Offset(x, 24),
        Offset(x, 126),
        Paint()
          ..strokeWidth = 0.6
          ..color = edge.color.withValues(alpha: 0.5),
      );
    }
    for (final (l, t, r, b) in const [
      (12.0, 4.0, 25.0, 9.0),
      (13.5, 9.0, 23.5, 19.0),
      (12.0, 19.0, 25.0, 22.5),
      (12.5, 126.0, 24.5, 130.0),
    ]) {
      final band = RRect.fromLTRBR(l, t, r, b, const Radius.circular(1.6));
      canvas.drawRRect(band, Paint()..color = WoodMaterials.goldRim);
      canvas.drawRRect(band, edge);
    }
    // Pedals, coming out from under the pedestal.
    for (var i = 0; i < 4; i++) {
      final x = 24 + i * 8.5;
      canvas.drawLine(
        Offset(x, 143),
        Offset(x - 3.5, 147.5),
        Paint()
          ..strokeWidth = 2.6
          ..strokeCap = StrokeCap.round
          ..color = WoodMaterials.goldRim,
      );
    }
    _block(canvas, edge, 10, 134, 63, 144, 3);
  }

  void _paintOther(Canvas canvas, Paint edge) {
    // The flute, behind the violin.
    canvas
      ..save()
      ..translate(74, 82)
      ..rotate(0.2);
    void metal(RRect shape) {
      canvas.drawRRect(shape, Paint()..color = WoodMaterials.goldRim);
      canvas.drawRRect(shape, edge);
    }

    metal(RRect.fromLTRBR(-3.5, -62, 3.5, 62, const Radius.circular(2)));
    metal(RRect.fromLTRBR(-4.5, -30, 4.5, -26, const Radius.circular(1.5)));
    for (final y in const [-8.0, 2.0, 12.0, 26.0, 36.0, 46.0]) {
      canvas.drawCircle(Offset(0, y), 2.2, edge);
    }
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(0, -46), width: 3.4, height: 5),
      edge,
    );
    canvas.restore();

    // The violin, leaning the other way.
    canvas
      ..save()
      ..translate(44, 0)
      ..translate(0, 100)
      ..rotate(-0.14)
      ..translate(0, -100);
    final body = Path()
      ..moveTo(0, 62)
      ..cubicTo(14, 60, 23, 68, 20, 81)
      ..quadraticBezierTo(19, 86, 21, 88)
      ..cubicTo(13, 92, 13, 101, 22, 105)
      ..quadraticBezierTo(21, 107, 23, 110)
      ..cubicTo(31, 124, 22, 143, 0, 143)
      ..cubicTo(-22, 143, -31, 124, -23, 110)
      ..quadraticBezierTo(-21, 107, -22, 105)
      ..cubicTo(-13, 101, -13, 92, -21, 88)
      ..quadraticBezierTo(-19, 86, -20, 81)
      ..cubicTo(-23, 68, -14, 60, 0, 62)
      ..close();
    _part(canvas, body, edge);
    // f-holes.
    for (final s in const [1.0, -1.0]) {
      canvas.drawPath(
        Path()
          ..moveTo(8 * s, 93)
          ..cubicTo(12 * s, 97, 7 * s, 104, 12 * s, 109),
        edge,
      );
    }
    // Pegs, scroll and neck, then the dark fingerboard and tailpiece.
    for (final (y, s) in const [(19.0, 1.0), (24.0, -1.0), (29.0, 1.0)]) {
      canvas.drawLine(
        Offset(0, y),
        Offset(8.5 * s, y - 1),
        Paint()
          ..strokeWidth = 3
          ..strokeCap = StrokeCap.round
          ..color = edge.color,
      );
    }
    _part(canvas, Path()..addOval(const Rect.fromLTRB(-5.5, 5, 5.5, 16)), edge);
    _block(canvas, edge, -3.2, 14, 3.2, 66, 1);
    final dark = Paint()..color = edge.color;
    canvas.drawPath(
      Path()
        ..moveTo(-2.6, 34)
        ..lineTo(2.6, 34)
        ..lineTo(4, 88)
        ..lineTo(-4, 88)
        ..close(),
      dark,
    );
    canvas.drawPath(
      Path()
        ..moveTo(-4.5, 115)
        ..lineTo(4.5, 115)
        ..lineTo(2.4, 137)
        ..lineTo(-2.4, 137)
        ..close(),
      dark,
    );
    for (final x in const [-2.4, -0.8, 0.8, 2.4]) {
      canvas.drawLine(
        Offset(x * 0.7, 34),
        Offset(x * 1.4, 116),
        Paint()
          ..strokeWidth = 0.6
          ..color = _wood.surfaceHi,
      );
    }
    canvas.drawLine(
      const Offset(-7, 104),
      const Offset(7, 104),
      Paint()
        ..strokeWidth = 2
        ..strokeCap = StrokeCap.round
        ..color = edge.color,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_InstrumentPainter old) =>
      old.harp != harp || old.theme != theme;
}
