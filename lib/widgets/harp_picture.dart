import 'package:flutter/material.dart';

import '../models/harp_type.dart';
import '../theme/app_theme.dart';

/// A small drawing of a lever or a pedal harp in the theme's own wood and
/// string colours, for telling the two apart at a glance: levers under the
/// neck and a bowed pillar, or a crowned column with pedals at its foot. It
/// shows fewer strings than the real harp has. Decorative: no semantics.
class HarpPicture extends StatelessWidget {
  final HarpType harp;
  final TunerThemeData theme;
  final double height;

  const HarpPicture({
    super.key,
    required this.harp,
    required this.theme,
    required this.height,
  });

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: CustomPaint(
      size: Size(height * _HarpPainter.width / _HarpPainter.height, height),
      painter: _HarpPainter(harp, theme),
    ),
  );
}

/// Drawn on a 104 × 150 board, scaled to the widget.
class _HarpPainter extends CustomPainter {
  static const width = 104.0;
  static const height = 150.0;

  final HarpType harp;
  final TunerThemeData theme;

  const _HarpPainter(this.harp, this.theme);

  @override
  void paint(Canvas canvas, Size size) {
    final k = size.height / height;
    canvas.scale(k);
    switch (harp) {
      case HarpType.leverHarp:
        _paintLever(canvas, _edge(k));
      case HarpType.pedalHarp:
        _paintPedal(canvas, _edge(k));
    }
  }

  // Outline: about 1.4 px on screen at any size.
  Paint _edge(double k) {
    final dark = theme.brightness == Brightness.dark;
    return Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4 / k
      ..strokeJoin = StrokeJoin.round
      ..color = Color.lerp(
        theme.neck.colors.last,
        dark ? Colors.white : Colors.black,
        dark ? 0.35 : 0.45,
      )!;
  }

  Color get _metal => theme.isWood || theme.brightness == Brightness.light
      ? WoodMaterials.goldRim
      : theme.textSecondary;

  /// A wooden part: the neck rail's gradient with an outline.
  void _part(Canvas canvas, Path path, Paint edge) {
    final colors = theme.neck.colors;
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
      canvas.drawRRect(band, Paint()..color = _metal);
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
          ..color = _metal,
      );
    }
    _block(canvas, edge, 10, 134, 63, 144, 3);
  }

  @override
  bool shouldRepaint(_HarpPainter old) =>
      old.harp != harp || old.theme != theme;
}
