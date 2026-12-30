import 'dart:ui' as ui;

import 'package:flutter/material.dart';

/// 豪华「毛玻璃」面板：背后真实模糊 + 上下玻璃渐变 + 顶部高光 + 描边。
///
/// 用法与普通容器一致，只是多了一层磨砂质感：
/// ```dart
/// GlassSurface(
///   radius: 26,
///   padding: const EdgeInsets.all(20),
///   child: ...,
/// )
/// ```
class GlassSurface extends StatelessWidget {
  const GlassSurface({
    super.key,
    required this.child,
    this.radius = 26,
    this.padding = EdgeInsets.zero,
    this.blur = 18,
    this.tint = const Color(0x33FFFFFF),
    this.tintBottom = const Color(0x0DFFFFFF),
    this.borderOpacity = 0.5,
    this.glow,
    this.shadowOpacity = 0.35,
    this.sheen = true,
    this.width,
    this.height,
  });

  final Widget child;
  final double radius;
  final EdgeInsetsGeometry padding;
  final double blur;

  /// 左上角的玻璃底色（通常带一点主题色）。
  final Color tint;

  /// 右下角的玻璃底色，一般更透明。
  final Color tintBottom;

  /// 描边亮度（0..1），按压时调高会产生「点亮」的感觉。
  final double borderOpacity;

  /// 可选的外发光颜色。
  final Color? glow;

  final double shadowOpacity;

  /// 顶部斜向高光条。
  final bool sheen;

  final double? width;
  final double? height;

  @override
  Widget build(BuildContext context) {
    final br = BorderRadius.circular(radius);
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: br,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: shadowOpacity),
            blurRadius: 26,
            offset: const Offset(0, 12),
          ),
          if (glow != null)
            BoxShadow(
              color: glow!.withValues(alpha: 0.3),
              blurRadius: 28,
              spreadRadius: 1,
            ),
        ],
      ),
      child: ClipRRect(
        borderRadius: br,
        child: BackdropFilter(
          filter: ui.ImageFilter.blur(sigmaX: blur, sigmaY: blur),
          child: Container(
            width: width,
            height: height,
            decoration: BoxDecoration(
              borderRadius: br,
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [tint, tintBottom],
              ),
              border: Border.all(
                color: Colors.white.withValues(alpha: borderOpacity),
                width: 1.2,
              ),
            ),
            child: Stack(
              children: [
                if (sheen)
                  Positioned.fill(
                    child: IgnorePointer(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.center,
                            colors: [
                              Colors.white.withValues(alpha: 0.22),
                              Colors.white.withValues(alpha: 0.0),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                Padding(padding: padding, child: child),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
