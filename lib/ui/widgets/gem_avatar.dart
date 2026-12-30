import 'dart:math' as math;

import 'package:flutter/material.dart';

/// 首页吉祥物：一颗会呼吸、会眨眼的宝石，带光环和环绕星点。
class GemAvatar extends StatefulWidget {
  const GemAvatar({
    super.key,
    this.size = 150,
    this.accent = const Color(0xFF38BDF8),
  });

  final double size;
  final Color accent;

  @override
  State<GemAvatar> createState() => _GemAvatarState();
}

class _GemAvatarState extends State<GemAvatar> with SingleTickerProviderStateMixin {
  late final AnimationController _c;

  @override
  void initState() {
    super.initState();
    _c = AnimationController(vsync: this, duration: const Duration(seconds: 5))..repeat();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  /// 每 5 秒眨一次眼（极短的一瞬间）：返回眼睛的纵向缩放。
  double _blink() {
    final phase = _c.value;
    final d = (phase - 0.62).abs();
    if (d > 0.03) return 1.0;
    return 0.12 + (d / 0.03) * 0.88;
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.size;
    return SizedBox(
      width: s,
      height: s * 1.08,
      child: AnimatedBuilder(
        animation: _c,
        builder: (context, _) {
          final t = _c.value * math.pi * 2;
          final bob = math.sin(t) * s * 0.035;
          return Stack(
            alignment: Alignment.center,
            clipBehavior: Clip.none,
            children: [
              // 背后的光晕
              Container(
                width: s * 1.02,
                height: s * 1.02,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      widget.accent.withValues(alpha: 0.4),
                      widget.accent.withValues(alpha: 0.0),
                    ],
                  ),
                ),
              ),
              // 宝石本体
              Transform.translate(
                offset: Offset(0, bob),
                child: SizedBox(
                  width: s,
                  height: s * 0.92,
                  child: CustomPaint(
                    painter: _FaceGemPainter(accent: widget.accent, blink: _blink()),
                  ),
                ),
              ),
              // 环绕星点与光环
              Positioned.fill(
                child: CustomPaint(
                  painter: _OrbitPainter(phase: t, color: widget.accent),
                ),
              ),
              // 底部投影
              Positioned(
                bottom: s * 0.01,
                child: Container(
                  width: s * 0.52,
                  height: s * 0.075,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(s),
                    gradient: RadialGradient(
                      colors: [
                        Colors.black.withValues(alpha: 0.42),
                        Colors.black.withValues(alpha: 0.0),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// 画一颗有笑脸的切面宝石。
class _FaceGemPainter extends CustomPainter {
  const _FaceGemPainter({required this.accent, required this.blink});

  final Color accent;
  final double blink;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final deep = Color.lerp(accent, const Color(0xFF0A1030), 0.72)!;
    final mid = Color.lerp(accent, Colors.white, 0.38)!;

    // 底座阴影
    canvas.drawOval(
      Rect.fromCenter(center: Offset(w * 0.5, h * 0.98), width: w * 0.46, height: h * 0.06),
      Paint()
        ..color = Colors.black.withValues(alpha: 0.4)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, w * 0.03),
    );

    // 宝石轮廓：梯台冠部 + 尖底亭部
    final body = Path()
      ..moveTo(w * 0.20, h * 0.13)
      ..lineTo(w * 0.80, h * 0.13)
      ..lineTo(w * 0.94, h * 0.40)
      ..lineTo(w * 0.50, h * 0.97)
      ..lineTo(w * 0.06, h * 0.40)
      ..close();

    // 外发光
    canvas.drawPath(
      body,
      Paint()
        ..color = accent.withValues(alpha: 0.55)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, w * 0.09),
    );

    // 主体渐变
    canvas.drawPath(
      body,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [const Color(0xFFF2FCFF), mid, accent, deep],
          stops: const [0.0, 0.2, 0.56, 1.0],
        ).createShader(Offset.zero & size),
    );

    // 切面线
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(1.0, w * 0.014)
      ..strokeJoin = StrokeJoin.round
      ..color = Colors.white.withValues(alpha: 0.55);
    final facets = Path()
      ..moveTo(w * 0.20, h * 0.13)
      ..lineTo(w * 0.16, h * 0.40)
      ..moveTo(w * 0.80, h * 0.13)
      ..lineTo(w * 0.84, h * 0.40)
      ..moveTo(w * 0.06, h * 0.40)
      ..lineTo(w * 0.16, h * 0.40)
      ..lineTo(w * 0.50, h * 0.55)
      ..lineTo(w * 0.84, h * 0.40)
      ..lineTo(w * 0.94, h * 0.40)
      ..moveTo(w * 0.50, h * 0.55)
      ..lineTo(w * 0.50, h * 0.97)
      ..moveTo(w * 0.28, h * 0.40)
      ..lineTo(w * 0.50, h * 0.55)
      ..lineTo(w * 0.72, h * 0.40);
    canvas.drawPath(facets, line);

    // 外轮廓亮边
    canvas.drawPath(
      body,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(1.2, w * 0.02)
        ..strokeJoin = StrokeJoin.round
        ..color = Colors.white.withValues(alpha: 0.72),
    );

    // 左上镜面高光
    canvas.save();
    canvas.translate(w * 0.31, h * 0.23);
    canvas.rotate(-0.5);
    canvas.drawOval(
      Rect.fromCenter(center: Offset.zero, width: w * 0.24, height: h * 0.09),
      Paint()
        ..color = Colors.white.withValues(alpha: 0.62)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, w * 0.02),
    );
    canvas.restore();

    // 腮红
    final blush = Paint()
      ..color = const Color(0xFFFF7AB6).withValues(alpha: 0.4)
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, w * 0.025);
    canvas.drawCircle(Offset(w * 0.26, h * 0.66), w * 0.065, blush);
    canvas.drawCircle(Offset(w * 0.74, h * 0.66), w * 0.065, blush);

    // 眼睛
    for (final ex in [0.36, 0.64]) {
      final eye = Offset(w * ex, h * 0.56);
      canvas.save();
      canvas.translate(eye.dx, eye.dy);
      canvas.scale(1, blink);
      canvas.drawOval(
        Rect.fromCenter(center: Offset.zero, width: w * 0.15, height: h * 0.19),
        Paint()..color = const Color(0xFFFFFFFF).withValues(alpha: 0.96),
      );
      // 瞳孔
      canvas.drawCircle(
        Offset(0, h * 0.012),
        w * 0.038,
        Paint()..color = const Color(0xFF15103A),
      );
      // 眼中高光
      canvas.drawCircle(
        Offset(-w * 0.016, -h * 0.012),
        w * 0.015,
        Paint()..color = Colors.white,
      );
      canvas.restore();
    }

    // 微笑
    final smile = Path()
      ..moveTo(w * 0.43, h * 0.70)
      ..quadraticBezierTo(w * 0.50, h * 0.80, w * 0.57, h * 0.70);
    canvas.drawPath(
      smile,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(1.6, w * 0.028)
        ..strokeCap = StrokeCap.round
        ..color = Colors.white.withValues(alpha: 0.9),
    );

    // 右上角的小闪光
    _drawSparkle(canvas, Offset(w * 0.86, h * 0.1), w * 0.075, Colors.white, 0.9);
  }

  @override
  bool shouldRepaint(covariant _FaceGemPainter old) => old.accent != accent || old.blink != blink;
}

/// 环绕宝石旋转的星点和一段弧形光环。
class _OrbitPainter extends CustomPainter {
  const _OrbitPainter({required this.phase, required this.color});

  final double phase;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height * 0.5;
    final rx = size.width * 0.5;
    final ry = size.width * 0.21;
    final rect = Rect.fromCenter(center: Offset(cx, cy), width: rx * 2, height: ry * 2);

    // 两段弧线
    final ring = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(1.0, size.width * 0.012)
      ..strokeCap = StrokeCap.round
      ..shader = SweepGradient(
        colors: [
          color.withValues(alpha: 0.0),
          color.withValues(alpha: 0.5),
          color.withValues(alpha: 0.0),
        ],
      ).createShader(rect);
    canvas.drawArc(rect, phase * 0.4, math.pi * 0.62, false, ring);
    canvas.drawArc(rect, math.pi + phase * 0.4, math.pi * 0.62, false, ring);

    // 两颗绕行的星点
    for (final shift in [0.0, math.pi]) {
      final a = phase + shift;
      final p = Offset(cx + rx * math.cos(a), cy + ry * math.sin(a));
      final twinkle = 0.55 + 0.45 * math.sin(phase * 2 + shift);
      _drawSparkle(canvas, p, size.width * 0.06 * twinkle, Colors.white, 0.95);
    }
  }

  @override
  bool shouldRepaint(covariant _OrbitPainter old) => old.phase != phase || old.color != color;
}

/// 四角星形闪光。
void _drawSparkle(Canvas canvas, Offset c, double r, Color color, double alpha) {
  if (r <= 0.4) return;
  final path = Path()
    ..moveTo(c.dx, c.dy - r)
    ..quadraticBezierTo(c.dx + r * 0.16, c.dy - r * 0.16, c.dx + r, c.dy)
    ..quadraticBezierTo(c.dx + r * 0.16, c.dy + r * 0.16, c.dx, c.dy + r)
    ..quadraticBezierTo(c.dx - r * 0.16, c.dy + r * 0.16, c.dx - r, c.dy)
    ..quadraticBezierTo(c.dx - r * 0.16, c.dy - r * 0.16, c.dx, c.dy - r)
    ..close();
  canvas.drawPath(
    path,
    Paint()
      ..color = color.withValues(alpha: alpha)
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, r * 0.12),
  );
}
