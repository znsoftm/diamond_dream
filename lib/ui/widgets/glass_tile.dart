import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'glass_surface.dart';

/// 玻璃质感的次级按钮（入口磁贴）：图标徽章 + 文字，按压有缩放和点亮。
class GlassTile extends StatefulWidget {
  const GlassTile({
    super.key,
    required this.label,
    required this.icon,
    required this.onTap,
    this.accent = const Color(0xFF8B5CF6),
    this.height = 56,
    this.expand = false,
    this.fontSize = 14,
  });

  final String label;
  final IconData icon;
  final VoidCallback onTap;

  /// 该入口的主题色（图标徽章 / 按压发光）。
  final Color accent;

  final double height;

  /// true 时铺满可用宽度（放在 Row 里时配合 Expanded 使用）。
  final bool expand;

  final double fontSize;

  @override
  State<GlassTile> createState() => _GlassTileState();
}

class _GlassTileState extends State<GlassTile> {
  bool _down = false;

  void _setDown(bool v) {
    if (_down != v && mounted) setState(() => _down = v);
  }

  @override
  Widget build(BuildContext context) {
    final accent = widget.accent;
    final tint = Color.lerp(accent, const Color(0xFF1B1444), 0.76)!.withValues(alpha: 0.66);
    final tintBottom = Color.lerp(accent, const Color(0xFF070318), 0.9)!.withValues(alpha: 0.5);
    final iconColor = Color.lerp(accent, Colors.white, 0.55)!;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => _setDown(true),
      onTapCancel: () => _setDown(false),
      onTapUp: (_) {
        _setDown(false);
        HapticFeedback.selectionClick();
        widget.onTap();
      },
      child: AnimatedScale(
        scale: _down ? 0.94 : 1.0,
        duration: const Duration(milliseconds: 90),
        child: GlassSurface(
          radius: 20,
          blur: 16,
          tint: tint,
          tintBottom: tintBottom,
          borderOpacity: _down ? 0.85 : 0.42,
          glow: _down ? accent : null,
          shadowOpacity: 0.22,
          width: widget.expand ? double.infinity : null,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: SizedBox(
            height: widget.height,
            child: Row(
              mainAxisSize: widget.expand ? MainAxisSize.max : MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        accent.withValues(alpha: 0.45),
                        accent.withValues(alpha: 0.08),
                      ],
                    ),
                    border: Border.all(color: accent.withValues(alpha: 0.6), width: 1.1),
                    boxShadow: [
                      BoxShadow(color: accent.withValues(alpha: 0.35), blurRadius: 10),
                    ],
                  ),
                  child: Icon(widget.icon, size: 18, color: iconColor),
                ),
                const SizedBox(width: 10),
                Flexible(
                  child: Text(
                    widget.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: widget.fontSize,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.2,
                      color: Colors.white.withValues(alpha: 0.94),
                      shadows: const [
                        Shadow(color: Color(0x99000000), offset: Offset(0, 1), blurRadius: 4),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// 主行动按钮（开始游戏）：宽大的渐变玻璃胶囊，按下下沉 + 发光。
class GlassButton extends StatefulWidget {
  const GlassButton({
    super.key,
    required this.label,
    required this.onTap,
    this.icon,
    this.height = 68,
    this.fontSize = 24,
    this.width,
    this.accentA = const Color(0xFF8B5CF6),
    this.accentB = const Color(0xFFEC4899),
  });

  final String label;
  final VoidCallback? onTap;
  final IconData? icon;
  final double height;
  final double fontSize;

  /// 不传时铺满可用宽度。
  final double? width;

  final Color accentA;
  final Color accentB;

  @override
  State<GlassButton> createState() => _GlassButtonState();
}

class _GlassButtonState extends State<GlassButton> {
  bool _down = false;

  void _setDown(bool v) {
    if (_down != v && mounted) setState(() => _down = v);
  }

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onTap != null;
    final h = widget.height;
    final r = h * 0.34;
    final a = widget.accentA;
    final b = widget.accentB;
    return Opacity(
      opacity: enabled ? 1 : 0.45,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: enabled ? (_) => _setDown(true) : null,
        onTapCancel: () => _setDown(false),
        onTapUp: enabled
            ? (_) {
                _setDown(false);
                HapticFeedback.heavyImpact();
                widget.onTap!.call();
              }
            : null,
        child: AnimatedScale(
          scale: _down ? 0.975 : 1.0,
          duration: const Duration(milliseconds: 90),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 90),
            width: widget.width ?? double.infinity,
            height: h,
            transform: Matrix4.translationValues(0, _down ? 3 : 0, 0),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(r),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color.lerp(a, Colors.white, 0.3)!,
                  a,
                  b,
                  Color.lerp(b, const Color(0xFF240A44), 0.55)!,
                ],
                stops: const [0.0, 0.26, 0.68, 1.0],
              ),
              border: Border.all(color: Colors.white.withValues(alpha: 0.55), width: 1.4),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.55),
                  offset: Offset(0, _down ? 2 : 10),
                  blurRadius: _down ? 8 : 24,
                ),
                BoxShadow(
                  color: a.withValues(alpha: _down ? 0.3 : 0.5),
                  blurRadius: 32,
                  spreadRadius: 1,
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(r),
              child: Stack(
                children: [
                  // 顶部镜面反光
                  Positioned(
                    top: 0,
                    left: 0,
                    right: 0,
                    height: h * 0.52,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Colors.white.withValues(alpha: 0.42),
                            Colors.white.withValues(alpha: 0.0),
                          ],
                        ),
                      ),
                    ),
                  ),
                  // 斜向高光条
                  Positioned(
                    top: -h * 0.3,
                    left: h * 0.55,
                    child: Transform.rotate(
                      angle: 0.42,
                      child: Container(
                        width: h * 0.32,
                        height: h * 1.8,
                        color: Colors.white.withValues(alpha: 0.12),
                      ),
                    ),
                  ),
                  Center(
                    child: Padding(
                      padding: EdgeInsets.symmetric(horizontal: h * 0.3),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (widget.icon != null) ...[
                            Container(
                              width: h * 0.56,
                              height: h * 0.56,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: RadialGradient(
                                  colors: [
                                    Colors.white.withValues(alpha: 0.36),
                                    Colors.white.withValues(alpha: 0.06),
                                  ],
                                ),
                                border: Border.all(
                                  color: Colors.white.withValues(alpha: 0.55),
                                  width: 1.2,
                                ),
                              ),
                              child: Icon(
                                widget.icon,
                                size: h * 0.36,
                                color: Colors.white,
                                shadows: const [
                                  Shadow(color: Color(0x66000000), blurRadius: 6),
                                ],
                              ),
                            ),
                            SizedBox(width: h * 0.22),
                          ],
                          Flexible(
                            child: Text(
                              widget.label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: widget.fontSize,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 4,
                                shadows: const [
                                  Shadow(
                                    color: Color(0xAA000000),
                                    offset: Offset(0, 2),
                                    blurRadius: 6,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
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

/// 圆形玻璃图标按钮（音效 / 音乐开关）。
class GlassIconButton extends StatefulWidget {
  const GlassIconButton({
    super.key,
    required this.icon,
    required this.onTap,
    this.active = true,
    this.accent = const Color(0xFF8B5CF6),
    this.size = 46,
    this.semanticLabel,
  });

  final IconData icon;
  final VoidCallback onTap;
  final bool active;
  final Color accent;
  final double size;
  final String? semanticLabel;

  @override
  State<GlassIconButton> createState() => _GlassIconButtonState();
}

class _GlassIconButtonState extends State<GlassIconButton> {
  @override
  Widget build(BuildContext context) {
    final active = widget.active;
    final iconColor = active ? Color.lerp(widget.accent, Colors.white, 0.6)! : Colors.white.withValues(alpha: 0.42);
    final child = GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        HapticFeedback.selectionClick();
        widget.onTap();
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        width: widget.size,
        height: widget.size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: active
                ? [Colors.white.withValues(alpha: 0.26), widget.accent.withValues(alpha: 0.22)]
                : [Colors.white.withValues(alpha: 0.1), Colors.white.withValues(alpha: 0.03)],
          ),
          border: Border.all(
            color: active
                ? widget.accent.withValues(alpha: 0.75)
                : Colors.white.withValues(alpha: 0.18),
            width: 1.2,
          ),
          boxShadow: active
              ? [BoxShadow(color: widget.accent.withValues(alpha: 0.4), blurRadius: 14, spreadRadius: 0.5)]
              : const [],
        ),
        child: Icon(widget.icon, size: widget.size * 0.46, color: iconColor),
      ),
    );
    if (widget.semanticLabel == null) return child;
    return Tooltip(message: widget.semanticLabel!, child: child);
  }
}
