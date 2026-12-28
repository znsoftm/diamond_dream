import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';

import '../../models/gem.dart';
import '../../services/progress_store.dart';
import '../../theme/backdrop_style.dart';
import '../../theme/gem_style.dart';

/// Night-sky gradient behind every screen; follows the selected backdrop skin.
class Backdrop extends StatelessWidget {
  const Backdrop({super.key});

  @override
  Widget build(BuildContext context) {
    return Positioned.fill(
      child: AnimatedBuilder(
        animation: ProgressStore.instance,
        builder: (context, _) {
          final skin = BackdropStyles.byId(ProgressStore.instance.backdropId);
          return AnimatedContainer(
            duration: const Duration(milliseconds: 420),
            curve: Curves.easeOutCubic,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: skin.gradient,
                stops: const [0.0, 0.55, 1.0],
              ),
            ),
            child: Stack(
              fit: StackFit.expand,
              children: [
                DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: RadialGradient(
                      center: const Alignment(0.0, -1.15),
                      radius: 1.3,
                      colors: [
                        skin.glow.withValues(alpha: 0.34),
                        skin.glow.withValues(alpha: 0.09),
                        skin.glow.withValues(alpha: 0.0),
                      ],
                      stops: const [0.0, 0.45, 1.0],
                    ),
                  ),
                ),
                DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: RadialGradient(
                      center: const Alignment(0.0, 1.3),
                      radius: 1.0,
                      colors: [
                        skin.glow.withValues(alpha: 0.14),
                        skin.glow.withValues(alpha: 0.0),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

/// Tiny coloured dust motes drifting behind the menus.
class Motes extends StatefulWidget {
  const Motes({super.key, this.count = 18});

  final int count;

  @override
  State<Motes> createState() => _MotesState();
}

class _MotesState extends State<Motes> with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  late final List<_Mote> _motes;
  final ValueNotifier<int> _tick = ValueNotifier<int>(0);

  @override
  void initState() {
    super.initState();
    final rnd = math.Random(7);
    _motes = List.generate(
      widget.count,
      (_) => _Mote(
        rnd.nextDouble() * 0.5 + 0.12,
        rnd.nextDouble() * 0.5 + 0.18,
        rnd.nextDouble() * math.pi * 2,
        rnd.nextDouble() * 12 + 4,
        rnd.nextInt(GemStyles.order.length),
      ),
    );
    _ticker = createTicker((_) {
      _tick.value++;
      for (final m in _motes) {
        m.y -= m.speed * 0.001;
        if (m.y < -0.05) m.y = 1.05;
        m.phase += 0.01;
      }
    })..start();
  }

  @override
  void dispose() {
    _ticker.dispose();
    _tick.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Positioned.fill(
      child: IgnorePointer(
        child: CustomPaint(painter: _MotesPainter(_motes, _tick)),
      ),
    );
  }
}

class _Mote {
  _Mote(this.x, this.y, this.phase, this.speed, this.colorIndex);

  double x;
  double y;
  double phase;
  final double speed;
  final int colorIndex;
}

class _MotesPainter extends CustomPainter {
  _MotesPainter(this.motes, this.tick)
      : super(repaint: Listenable.merge([tick, ProgressStore.instance]));

  final List<_Mote> motes;
  final ValueNotifier<int> tick;

  @override
  void paint(Canvas canvas, Size size) {
    final skin = BackdropStyles.byId(ProgressStore.instance.backdropId);
    for (final m in motes) {
      final color = GemStyles.order[m.colorIndex];
      final st = GemStyles.of(color);
      final cx = (m.x + math.sin(m.phase) * 0.04) * size.width;
      final cy = m.y * size.height;
      final r = 1.2 + (m.colorIndex % 3) * 0.8;
      // Gems keep their hue; motes take a touch of the skin's accent light.
      final dust = Color.lerp(st.light, skin.glow, 0.28)!;
      final paint = Paint()
        ..color = dust.withValues(alpha: 0.35)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3);
      canvas.drawCircle(Offset(cx, cy), r, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _MotesPainter oldDelegate) => true;
}

/// Chunky glossy button with a 3D "press down" feel.
class GoldButton extends StatefulWidget {
  const GoldButton({
    super.key,
    required this.label,
    required this.onTap,
    this.icon,
    this.width = 260,
    this.height = 62,
    this.gradient = const [Color(0xFFFFE08A), Color(0xFFF2A93B), Color(0xFFB86A12)],
    this.shadow = const Color(0xFF3B1E02),
    this.foreground = const Color(0xFF3B1A02),
    this.fontSize = 22,
    this.enabled = true,
  });

  final String label;
  final VoidCallback? onTap;
  final IconData? icon;
  final double width;
  final double height;
  final List<Color> gradient;
  final Color shadow;
  final Color foreground;
  final double fontSize;
  final bool enabled;

  @override
  State<GoldButton> createState() => _GoldButtonState();
}

class _GoldButtonState extends State<GoldButton> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final enabled = widget.enabled && widget.onTap != null;
    final depth = _down ? 2.0 : 6.0;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: enabled ? (_) => setState(() => _down = true) : null,
      onTapCancel: () => setState(() => _down = false),
      onTapUp: enabled
          ? (_) {
              setState(() => _down = false);
              HapticFeedback.selectionClick();
              widget.onTap?.call();
            }
          : null,
      child: Opacity(
        opacity: enabled ? 1 : 0.45,
        child: Padding(
          padding: const EdgeInsets.only(top: 4),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 70),
            width: widget.width,
            height: widget.height,
            transform: Matrix4.translationValues(0, 6 - depth, 0),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: widget.gradient,
              ),
              boxShadow: [
                BoxShadow(
                  color: widget.shadow.withValues(alpha: 0.95),
                  offset: Offset(0, depth + 1),
                  blurRadius: depth * 1.4,
                ),
                BoxShadow(
                  color: widget.gradient.first.withValues(alpha: 0.35),
                  blurRadius: 18,
                  spreadRadius: 1,
                ),
              ],
              border: Border.all(color: Colors.white.withValues(alpha: 0.45), width: 1.2),
            ),
            child: Center(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (widget.icon != null) ...[
                    Icon(widget.icon, color: widget.foreground, size: widget.fontSize + 2),
                    const SizedBox(width: 8),
                  ],
                  Text(
                    widget.label,
                    style: TextStyle(
                      color: widget.foreground,
                      fontSize: widget.fontSize,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1.5,
                      shadows: [
                        Shadow(color: Colors.white.withValues(alpha: 0.6), offset: const Offset(0, 1)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

IconData specialIcon(SpecialType s) {
  switch (s) {
    case SpecialType.lineH:
      return Icons.swap_horiz_rounded;
    case SpecialType.lineV:
      return Icons.swap_vert_rounded;
    case SpecialType.bomb:
      return Icons.brightness_high_rounded;
    case SpecialType.rainbow:
      return Icons.auto_awesome_rounded;
    case SpecialType.none:
      return Icons.diamond_rounded;
  }
}
