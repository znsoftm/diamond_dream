import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../game/game_controller.dart';
import '../../models/board.dart';
import '../../models/gem.dart';
import '../../services/progress_store.dart';
import '../../theme/backdrop_style.dart';
import '../../theme/gem_style.dart';
import 'gem_painter.dart';

/// 8x8 playfield: painted gems, ice layers, selection/hint glow and
/// tap-to-select / drag-to-swap input.
class BoardView extends StatefulWidget {
  const BoardView({super.key, required this.controller});

  final GameController controller;

  @override
  State<BoardView> createState() => _BoardViewState();
}

class _BoardViewState extends State<BoardView> with SingleTickerProviderStateMixin {
  late final AnimationController _pulse;
  Pos? _panStart;
  Pos? _panLast;
  Offset _panOrigin = Offset.zero;
  bool _panFired = false;

  @override
  void initState() {
    super.initState();
    _pulse = AnimationController(vsync: this, duration: const Duration(milliseconds: 1100));
    widget.controller.addListener(_syncPulse);
  }

  @override
  void didUpdateWidget(covariant BoardView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_syncPulse);
      widget.controller.addListener(_syncPulse);
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_syncPulse);
    _pulse.dispose();
    super.dispose();
  }

  void _syncPulse() {
    final hinting = widget.controller.hintA != null && widget.controller.status == GameStatus.playing;
    if (hinting && !_pulse.isAnimating) {
      _pulse.repeat(reverse: true);
    } else if (!hinting && _pulse.isAnimating) {
      _pulse.stop();
      _pulse.value = 0;
    }
  }

  Pos? _cellOf(Offset local, double size) {
    final cell = size / Board.cols;
    final c = (local.dx / cell).floor();
    final r = (local.dy / cell).floor();
    if (r < 0 || r >= Board.rows || c < 0 || c >= Board.cols) return null;
    return Pos(r, c);
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, constraints) {
      final side = math.min(constraints.maxWidth, constraints.maxHeight);
      return SizedBox(
        width: side,
        height: side,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapUp: (d) {
            final p = _cellOf(d.localPosition, side);
            if (p != null) widget.controller.tapCell(p);
          },
          onPanStart: (d) {
            final p = _cellOf(d.localPosition, side);
            _panStart = p;
            _panLast = p;
            _panOrigin = d.localPosition;
            _panFired = false;
            if (p != null && widget.controller.selected != p) {
              widget.controller.tapCell(p);
            }
          },
          onPanUpdate: (d) {
            if (_panFired) return;
            final a = _panStart;
            if (a == null) return;
            final cell = side / Board.cols;
            final dx = d.localPosition.dx - _panOrigin.dx;
            final dy = d.localPosition.dy - _panOrigin.dy;
            // Fire as soon as the finger has moved a fraction of a cell in
            // either direction, so small boards feel the same as large ones.
            final threshold = math.max(cell * 0.28, 10.0);
            if (dx.abs() < threshold && dy.abs() < threshold) return;
            _panFired = true;
            final Pos b;
            if (dx.abs() >= dy.abs()) {
              b = Pos(a.r, a.c + (dx > 0 ? 1 : -1));
            } else {
              b = Pos(a.r + (dy > 0 ? 1 : -1), a.c);
            }
            if (b.r < 0 || b.r >= Board.rows || b.c < 0 || b.c >= Board.cols) return;
            _panLast = b;
            widget.controller.tapCell(b);
          },
          onPanEnd: (_) {
            final a = _panStart;
            final b = _panLast;
            final fired = _panFired;
            _panStart = null;
            _panLast = null;
            _panFired = false;
            if (!fired && a != null && b != null && a != b && a.isAdjacent(b)) {
              widget.controller.tapCell(b);
            }
          },
          onPanCancel: () {
            _panStart = null;
            _panLast = null;
            _panFired = false;
          },
          child: CustomPaint(
            painter: _BoardPainter(controller: widget.controller, pulse: _pulse),
            size: Size.square(side),
          ),
        ),
      );
    });
  }
}

class _BoardPainter extends CustomPainter {
  _BoardPainter({required this.controller, required this.pulse})
      : super(repaint: Listenable.merge([controller, pulse, ProgressStore.instance]));

  final GameController controller;
  final Animation<double> pulse;

  @override
  void paint(Canvas canvas, Size size) {
    final n = Board.cols;
    final cell = size.width / n;
    final rect = Offset.zero & size;
    final skin = BackdropStyles.byId(ProgressStore.instance.backdropId);
    final outer = RRect.fromRectAndRadius(rect, Radius.circular(cell * 0.42));

    // --- outer glow + frame
    canvas.drawRRect(
      outer.inflate(cell * 0.1),
      Paint()
        ..color = skin.glow.withValues(alpha: 0.28)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, cell * 0.35),
    );
    canvas.drawRRect(
      outer,
      Paint()
        ..shader = ui.Gradient.linear(rect.topLeft, rect.bottomRight, [
          skin.boardA,
          skin.boardB,
          skin.boardC,
        ], const [0.0, 0.45, 1.0]),
    );
    canvas.drawRRect(
      outer.inflate(1),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = cell * 0.07
        ..color = AppColors.gold.withValues(alpha: 0.38),
    );
    canvas.drawRRect(
      outer.deflate(cell * 0.09),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(1, cell * 0.025)
        ..color = Colors.white.withValues(alpha: 0.08),
    );

    final pad = cell * 0.055;
    final inner = cell - pad * 2;

    // --- static cell layer (holes + sockets)
    for (int r = 0; r < Board.rows; r++) {
      for (int c = 0; c < n; c++) {
        final cr = Rect.fromLTWH(c * cell + pad, r * cell + pad, inner, inner);
        final rr = RRect.fromRectAndRadius(cr, Radius.circular(cell * 0.2));
        if (controller.isHole(r, c)) {
          continue;
        }
        canvas.drawRRect(
          rr,
          Paint()
            ..shader = ui.Gradient.linear(cr.topLeft, cr.bottomRight, [
              skin.holeA,
              skin.holeB,
            ]),
        );
        canvas.drawRRect(
          rr,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = math.max(1, cell * 0.02)
            ..color = Colors.white.withValues(alpha: 0.05),
        );
      }
    }

    // --- selection / hint rings under the gems
    final sel = controller.selected;
    if (sel != null) {
      _cellRing(canvas, sel, cell, pad, AppColors.gold, 0.95, glow: 8);
    }
    final ha = controller.hintA;
    final hb = controller.hintB;
    if (ha != null && hb != null && controller.status == GameStatus.playing) {
      final t = pulse.value;
      for (final p in [ha, hb]) {
        _cellRing(canvas, p, cell, pad, Colors.white, 0.35 + 0.55 * t, glow: 10 + 10 * t);
      }
    }

    // --- gems and ice
    for (int r = 0; r < Board.rows; r++) {
      for (int c = 0; c < n; c++) {
        final g = controller.board.cells[r][c];
        if (g != null) {
          _gem(canvas, cell, r, c, g);
        }
      }
    }
    for (int r = 0; r < controller.iceGrid.length; r++) {
      final row = controller.iceGrid[r];
      for (int c = 0; c < row.length; c++) {
        final v = row[c];
        if (v > 0) _ice(canvas, cell, pad, r, c, v);
      }
    }

    // --- floating gain text
    if (controller.gainTimer > 0 && controller.gainPos != null && controller.lastGain > 0) {
      final gp = controller.gainPos!;
      final tt = (controller.gainTimer / 0.9).clamp(0.0, 1.0);
      final rise = (1 - tt) * cell * 0.9;
      final tp = TextPainter(
        text: TextSpan(
          text: '+${controller.lastGain}',
          style: TextStyle(
            fontSize: cell * 0.48,
            fontWeight: FontWeight.w900,
            color: AppColors.gold.withValues(alpha: tt),
            shadows: [
              Shadow(color: Colors.black.withValues(alpha: 0.8 * tt), blurRadius: cell * 0.1, offset: Offset(0, cell * 0.04)),
            ],
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      final cx = (gp.c + 0.5) * cell;
      final cy = (gp.r + 0.5) * cell - rise;
      tp.paint(canvas, Offset(cx - tp.width / 2, cy - tp.height / 2));
    }
  }

  void _cellRing(Canvas canvas, Pos p, double cell, double pad, Color color, double a, {double glow = 6}) {
    final cr = Rect.fromLTWH(p.c * cell + pad, p.r * cell + pad, cell - pad * 2, cell - pad * 2);
    final rr = RRect.fromRectAndRadius(cr.inflate(cell * 0.02), Radius.circular(cell * 0.24));
    canvas.drawRRect(
      rr,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = cell * 0.075
        ..color = color.withValues(alpha: a)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, glow),
    );
    canvas.drawRRect(
      rr,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(1.5, cell * 0.045)
        ..color = color.withValues(alpha: a),
    );
  }

  void _gem(Canvas canvas, double cell, int r, int c, Gem g) {
    final cx = (c + 0.5 + g.dx) * cell;
    final cy = (r + 0.5 + g.dy) * cell;
    final side = cell * 0.98 * g.scale;
    if (side <= 0.5) return;
    final glow = (g.flash > 0 ? g.flash.clamp(0.0, 1.0) : 0.0) +
        (controller.selected == Pos(r, c) ? 0.55 : 0.0);
    final painter = GemPainter(type: g.type, special: g.special, glow: glow.clamp(0.0, 1.0));

    canvas.save();
    canvas.translate(cx - side / 2, cy - side / 2);
    final alpha = g.alpha.clamp(0.0, 1.0);
    if (alpha < 0.99) {
      canvas.saveLayer(
        Rect.fromLTWH(-side * 0.2, -side * 0.2, side * 1.4, side * 1.4),
        Paint()..color = Color.fromRGBO(255, 255, 255, alpha),
      );
    }
    if (g.rot.abs() > 0.001) {
      canvas.translate(side / 2, side / 2);
      canvas.rotate(g.rot);
      canvas.translate(-side / 2, -side / 2);
    }
    painter.paint(canvas, Size.square(side));
    if (alpha < 0.99) canvas.restore();
    canvas.restore();
  }

  void _ice(Canvas canvas, double cell, double pad, int r, int c, int layers) {
    final cr = Rect.fromLTWH(c * cell + pad, r * cell + pad, cell - pad * 2, cell - pad * 2);
    final rr = RRect.fromRectAndRadius(cr, Radius.circular(cell * 0.2));
    final strength = layers >= 2 ? 0.62 : 0.34;
    canvas.drawRRect(
      rr,
      Paint()
        ..shader = ui.Gradient.linear(cr.topLeft, cr.bottomRight, [
          const Color(0xFFE8F8FF).withValues(alpha: strength),
          const Color(0xFF9FD8FF).withValues(alpha: strength * 0.75),
        ]),
    );
    canvas.drawRRect(
      rr.deflate(cell * 0.05),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(1, cell * 0.03)
        ..color = Colors.white.withValues(alpha: strength * 0.9),
    );
    // diagonal shine + cracks
    final p = Path()
      ..moveTo(cr.left + cell * 0.18, cr.bottom - cell * 0.16)
      ..lineTo(cr.right - cell * 0.16, cr.top + cell * 0.18);
    canvas.drawPath(
      p,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(1, cell * 0.03)
        ..strokeCap = StrokeCap.round
        ..color = Colors.white.withValues(alpha: strength * 0.9),
    );
    if (layers == 1) {
      final crack = Path()
        ..moveTo(cr.left + cell * 0.32, cr.top + cell * 0.2)
        ..lineTo(cr.left + cell * 0.5, cr.top + cell * 0.52)
        ..lineTo(cr.left + cell * 0.38, cr.bottom - cell * 0.22);
      canvas.drawPath(
        crack,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = math.max(1, cell * 0.025)
          ..color = const Color(0xFF5A7A9E).withValues(alpha: 0.55),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _BoardPainter oldDelegate) =>
      oldDelegate.controller != controller || oldDelegate.pulse != pulse;
}
