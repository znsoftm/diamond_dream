import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../models/gem.dart';
import '../../theme/gem_style.dart';

/// Paints a single gem with a layered, beveled, glassy "3D" look:
/// drop shadow, radial body gradient, inner facets, rim light, specular
/// highlight and special-gem overlays (line blast, bomb, rainbow star).
class GemPainter extends CustomPainter {
  final GemType type;
  final SpecialType special;

  /// 0..1 selection / hint glow strength.
  final double glow;

  const GemPainter({required this.type, this.special = SpecialType.none, this.glow = 0});

  @override
  void paint(Canvas canvas, Size size) {
    final r = math.min(size.width, size.height) * 0.5;
    final c = Offset(size.width / 2, size.height / 2 - r * 0.04);
    final style = GemStyles.of(type);

    // --- contact shadow on the board
    final shadowRect = Rect.fromCenter(center: c + Offset(0, r * 0.82), width: r * 1.5, height: r * 0.42);
    canvas.drawOval(
      shadowRect,
      Paint()
        ..color = Colors.black.withValues(alpha: 0.55)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, r * 0.16),
    );

    // --- outer glow when selected
    if (glow > 0.01) {
      canvas.drawCircle(
        c,
        r * 1.08,
        Paint()
          ..color = style.light.withValues(alpha: 0.75 * glow)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, r * 0.3),
      );
    }

    final pts = _shapePoints(type);
    final outer = _path(c, r, pts, 1.0);
    final inner = _path(c, r, pts, 0.54);

    // --- bevel: dark bottom-right rim then body
    canvas.drawPath(outer, Paint()..color = style.dark);
    final bodyRect = Rect.fromCircle(center: c, radius: r);
    final grad = ui.Gradient.radial(
      c + Offset(-r * 0.34, -r * 0.4),
      r * 1.75,
      [style.light, style.base, style.dark],
      [0.0, 0.48, 1.0],
    );
    canvas.save();
    canvas.clipPath(outer);
    canvas.drawRect(bodyRect.inflate(r * 0.2), Paint()..shader = grad);
    // bottom bounce-light
    canvas.drawCircle(
      c + Offset(r * 0.18, r * 0.78),
      r * 0.62,
      Paint()
        ..color = style.light.withValues(alpha: 0.42)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, r * 0.32),
    );
    canvas.restore();

    // --- rim light along the top-left edge
    canvas.drawPath(
      outer,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = r * 0.1
        ..shader = ui.Gradient.linear(
          c + Offset(-r, -r),
          c + Offset(r, r),
          [Colors.white.withValues(alpha: 0.92), Colors.white.withValues(alpha: 0.0), Colors.black.withValues(alpha: 0.35)],
          [0.0, 0.5, 1.0],
        ),
    );

    // --- crown facets
    final facet = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = r * 0.045
      ..color = Colors.white.withValues(alpha: 0.34);
    final facetDark = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = r * 0.04
      ..color = style.dark.withValues(alpha: 0.4);
    for (final p in _outerVertices(type)) {
      final o = c + Offset(p.dx, p.dy) * r;
      final i = c + Offset(p.dx, p.dy) * r * 0.54;
      canvas.drawLine(o, i, facet);
      canvas.drawLine(i + const Offset(1.2, 1.4), o + const Offset(1.2, 1.4), facetDark);
    }
    // table (flat top)
    canvas.drawPath(
      inner,
      Paint()..shader = ui.Gradient.linear(c + Offset(-r * 0.5, -r * 0.55), c + Offset(r * 0.5, r * 0.55), [
        Colors.white.withValues(alpha: 0.62),
        style.light.withValues(alpha: 0.28),
        style.base.withValues(alpha: 0.45),
      ], const [0.0, 0.5, 1.0]),
    );
    canvas.drawPath(
      inner,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = r * 0.055
        ..color = Colors.white.withValues(alpha: 0.55),
    );

    // --- specular highlights
    canvas.save();
    canvas.translate(c.dx - r * 0.3, c.dy - r * 0.4);
    canvas.rotate(-0.45);
    canvas.drawOval(
      Rect.fromCenter(center: Offset.zero, width: r * 0.72, height: r * 0.36),
      Paint()
        ..color = Colors.white.withValues(alpha: 0.9)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, r * 0.07),
    );
    canvas.restore();
    canvas.drawCircle(c + Offset(r * 0.34, r * 0.42), r * 0.085, Paint()..color = Colors.white.withValues(alpha: 0.7));

    // --- special overlays
    switch (special) {
      case SpecialType.none:
        break;
      case SpecialType.lineH:
        _drawBlast(canvas, c, r, horizontal: true);
      case SpecialType.lineV:
        _drawBlast(canvas, c, r, horizontal: false);
      case SpecialType.bomb:
        _drawBomb(canvas, c, r);
      case SpecialType.rainbow:
        _drawRainbow(canvas, c, r);
    }
  }

  void _drawBlast(Canvas canvas, Offset c, double r, {required bool horizontal}) {
    canvas.save();
    if (!horizontal) {
      canvas.translate(c.dx, c.dy);
      canvas.rotate(math.pi / 2);
      canvas.translate(-c.dx, -c.dy);
    }
    final paint = Paint()
      ..color = Colors.white.withValues(alpha: 0.92)
      ..strokeWidth = r * 0.12
      ..strokeCap = StrokeCap.round
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, r * 0.04);
    canvas.drawLine(c + Offset(-r * 0.72, 0), c + Offset(r * 0.72, 0), paint);
    final arrow = Path()
      ..moveTo(c.dx - r * 0.95, c.dy)
      ..lineTo(c.dx - r * 0.58, c.dy - r * 0.26)
      ..lineTo(c.dx - r * 0.58, c.dy + r * 0.26)
      ..close();
    canvas.drawPath(arrow, Paint()..color = Colors.white);
    final arrow2 = Path()
      ..moveTo(c.dx + r * 0.95, c.dy)
      ..lineTo(c.dx + r * 0.58, c.dy - r * 0.26)
      ..lineTo(c.dx + r * 0.58, c.dy + r * 0.26)
      ..close();
    canvas.drawPath(arrow2, Paint()..color = Colors.white);
    canvas.restore();
  }

  void _drawBomb(Canvas canvas, Offset c, double r) {
    final ring = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = r * 0.11
      ..shader = ui.Gradient.sweep(
        c,
        const [Color(0xFFFFF3B0), Color(0xFFFF9F1C), Color(0xFFFFF3B0)],
        const [0.0, 0.5, 1.0],
      );
    canvas.drawCircle(c, r * 0.62, ring);
    final spark = Path()..fillType = PathFillType.evenOdd;
    const n = 4;
    for (int i = 0; i < n; i++) {
      final a = i * math.pi / n + math.pi / 4;
      final tip = c + Offset(math.cos(a), math.sin(a)) * r * 0.56;
      final l = c + Offset(math.cos(a - 0.2), math.sin(a - 0.2)) * r * 0.16;
      final rr = c + Offset(math.cos(a + 0.2), math.sin(a + 0.2)) * r * 0.16;
      spark
        ..moveTo(c.dx, c.dy)
        ..lineTo(l.dx, l.dy)
        ..lineTo(tip.dx, tip.dy)
        ..lineTo(rr.dx, rr.dy)
        ..close();
    }
    canvas.drawPath(spark, Paint()..color = Colors.white.withValues(alpha: 0.95));
  }

  void _drawRainbow(Canvas canvas, Offset c, double r) {
    final sweep = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = r * 0.13
      ..shader = ui.Gradient.sweep(c, const [
        Color(0xFFFF3B30),
        Color(0xFFFF9500),
        Color(0xFFFFCC00),
        Color(0xFF34C759),
        Color(0xFF00C7FF),
        Color(0xFF5856D6),
        Color(0xFFAF52DE),
        Color(0xFFFF3B30),
      ], const [0.0, 1/7, 2/7, 3/7, 4/7, 5/7, 6/7, 1.0]);
    canvas.drawCircle(c, r * 0.66, sweep);
    canvas.drawCircle(c, r * 0.34, Paint()..color = Colors.white.withValues(alpha: 0.95)..maskFilter = MaskFilter.blur(BlurStyle.normal, r * 0.08));
  }

  // ------------------------------------------------------------ geometry

  Path _path(Offset c, double r, List<Offset> pts, double k) {
    final p = Path();
    for (int i = 0; i < pts.length; i++) {
      final x = c.dx + pts[i].dx * r * k;
      final y = c.dy + pts[i].dy * r * k;
      if (i == 0) {
        p.moveTo(x, y);
      } else {
        p.lineTo(x, y);
      }
    }
    return p..close();
  }

  /// Vertices used to draw facet edges into the table.
  List<Offset> _outerVertices(GemType t) {
    switch (t) {
      case GemType.ruby:
        return _ring(8, -math.pi / 2 + math.pi / 8);
      case GemType.sapphire:
        return _superSquare(4);
      case GemType.emerald:
        return const [
          Offset(-0.5, -1), Offset(0.5, -1), Offset(1, -0.55), Offset(1, 0.55),
          Offset(0.5, 1), Offset(-0.5, 1), Offset(-1, 0.55), Offset(-1, -0.55),
        ];
      case GemType.topaz:
        return const [Offset(0, -1), Offset(0.86, 0), Offset(0, 1), Offset(-0.86, 0)];
      case GemType.amethyst:
        return _ring(6, -math.pi / 2);
      case GemType.aquamarine:
        return const [
          Offset(0, -1), Offset(0.74, -0.45), Offset(0.74, 0.45),
          Offset(0, 1), Offset(-0.74, 0.45), Offset(-0.74, -0.45),
        ];
      case GemType.citrine:
        return _ring(5, -math.pi / 2);
    }
  }

  /// Outline points (smoother than the facet vertices).
  List<Offset> _shapePoints(GemType t) {
    switch (t) {
      case GemType.ruby:
        return _ring(28, 0);
      case GemType.sapphire:
        return _superSquare(32);
      default:
        return _outerVertices(t);
    }
  }

  List<Offset> _ring(int n, double start) => List.generate(
        n,
        (i) => Offset(math.cos(start + i * 2 * math.pi / n), math.sin(start + i * 2 * math.pi / n)),
      );

  List<Offset> _superSquare(int n) => List.generate(n, (i) {
        final a = i * 2 * math.pi / n;
        double sp(double v, double e) => v.sign * math.pow(v.abs(), e).toDouble();
        return Offset(sp(math.cos(a), 0.58), sp(math.sin(a), 0.58));
      });

  @override
  bool shouldRepaint(GemPainter old) => old.type != type || old.special != special || old.glow != glow;
}
