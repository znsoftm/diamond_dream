import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../game/levels.dart';
import '../../services/audio_service.dart';
import '../../services/progress_store.dart';
import '../../theme/gem_style.dart';
import '../widgets/common.dart';
import '../widgets/gem_avatar.dart';
import '../widgets/glass_surface.dart';
import '../widgets/glass_tile.dart';
import '../widgets/update_dialog.dart';
import 'backdrop_screen.dart';
import 'level_select_screen.dart';

/// 豪华玻璃质感首页：一屏完整、不滚动，手机竖屏与横屏 / 平板各有排版。
class GlassHomeScreen extends StatefulWidget {
  const GlassHomeScreen({super.key});

  @override
  State<GlassHomeScreen> createState() => _GlassHomeScreenState();
}

class _GlassHomeScreenState extends State<GlassHomeScreen> {
  @override
  void initState() {
    super.initState();
    ProgressStore.instance.addListener(_refresh);
  }

  @override
  void dispose() {
    ProgressStore.instance.removeListener(_refresh);
    super.dispose();
  }

  void _refresh() {
    if (mounted) setState(() {});
  }

  void _startGame() {
    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => const LevelSelectScreen(),
    ));
  }

  void _openBackdrop() {
    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => const BackdropScreen(),
    ));
  }

  void _toggleSound(AudioService audio) {
    HapticFeedback.selectionClick();
    setState(() => audio.soundOn = !audio.soundOn);
  }

  void _toggleMusic(AudioService audio) {
    HapticFeedback.selectionClick();
    setState(() {
      audio.musicOn = !audio.musicOn;
      if (audio.musicOn) {
        audio.startMusic();
      } else {
        audio.stopMusic();
      }
    });
  }

  List<Widget> _audioButtons(AudioService audio) => [
        GlassIconButton(
          icon: audio.soundOn ? Icons.volume_up_rounded : Icons.volume_off_rounded,
          active: audio.soundOn,
          accent: const Color(0xFFF59E0B),
          onTap: () => _toggleSound(audio),
          semanticLabel: audio.soundOn ? '关闭音效' : '开启音效',
        ),
        const SizedBox(width: 10),
        GlassIconButton(
          icon: audio.musicOn ? Icons.music_note_rounded : Icons.music_off_rounded,
          active: audio.musicOn,
          accent: const Color(0xFF38BDF8),
          onTap: () => _toggleMusic(audio),
          semanticLabel: audio.musicOn ? '关闭音乐' : '开启音乐',
        ),
      ];

  @override
  Widget build(BuildContext context) {
    final store = ProgressStore.instance;
    final audio = AudioService.instance;
    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          const Backdrop(),
          const Motes(count: 26),
          SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 980),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(22, 10, 22, 14),
                  child: LayoutBuilder(
                    builder: (context, c) {
                      final landscape = c.maxWidth > c.maxHeight;
                      if (landscape) return _buildLandscape(c, store, audio);
                      return _buildPortrait(c, store, audio);
                    },
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ----------------------------------------------------------------- 竖屏

  Widget _buildPortrait(BoxConstraints c, ProgressStore store, AudioService audio) {
    final w = c.maxWidth;
    final h = c.maxHeight;
    final titleSize = math.min(w * 0.135, h * 0.085).clamp(32.0, 56.0);
    final avatarSize = math.min(w * 0.4, h * 0.2).clamp(90.0, 158.0);
    final panelWidth = math.min(w, 360.0);
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: _audioButtons(audio),
        ),
        Expanded(
          flex: 5,
          child: Center(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: _TitleBlock(titleSize: titleSize, avatarSize: avatarSize),
            ),
          ),
        ),
        _StarPanel(width: panelWidth, store: store),
        const Spacer(flex: 2),
        GlassButton(
          label: '开始游戏',
          icon: Icons.play_arrow_rounded,
          height: 66,
          fontSize: 24,
          onTap: _startGame,
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              child: GlassTile(
                label: '背景皮肤',
                icon: Icons.palette_rounded,
                accent: const Color(0xFFA855F7),
                expand: true,
                onTap: _openBackdrop,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: GlassTile(
                label: '检查更新',
                icon: Icons.system_update_rounded,
                accent: const Color(0xFF22D3EE),
                expand: true,
                onTap: () => UpdateDialog.show(context),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        const _Footer(),
      ],
    );
  }

  // ----------------------------------------------------------------- 横屏

  Widget _buildLandscape(BoxConstraints c, ProgressStore store, AudioService audio) {
    final w = c.maxWidth;
    final h = c.maxHeight;
    final titleSize = (h * 0.09).clamp(24.0, 42.0);
    final avatarSize = (h * 0.22).clamp(56.0, 100.0);
    final btnH = (h * 0.15).clamp(44.0, 58.0);
    final tileH = (h * 0.12).clamp(40.0, 50.0);
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: _audioButtons(audio),
        ),
        Expanded(
          child: Center(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: _TitleBlock(titleSize: titleSize, avatarSize: avatarSize),
            ),
          ),
        ),
        SizedBox(
          height: (h * 0.34).clamp(96.0, 150.0),
          child: Row(
            children: [
              Expanded(
                child: Center(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: _StarPanel(width: math.min(w * 0.42, 360), store: store),
                  ),
                ),
              ),
              const SizedBox(width: 22),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    GlassButton(
                      label: '开始游戏',
                      icon: Icons.play_arrow_rounded,
                      height: btnH,
                      fontSize: (btnH * 0.4).clamp(16.0, 22.0),
                      onTap: _startGame,
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: GlassTile(
                            label: '背景皮肤',
                            icon: Icons.palette_rounded,
                            accent: const Color(0xFFA855F7),
                            expand: true,
                            fontSize: (tileH * 0.3).clamp(11.0, 14.0),
                            height: tileH,
                            onTap: _openBackdrop,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: GlassTile(
                            label: '检查更新',
                            icon: Icons.system_update_rounded,
                            accent: const Color(0xFF22D3EE),
                            expand: true,
                            fontSize: (tileH * 0.3).clamp(11.0, 14.0),
                            height: tileH,
                            onTap: () => UpdateDialog.show(context),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        const _Footer(),
      ],
    );
  }
}

/// 吉祥物 + 标题 + 副标题。
class _TitleBlock extends StatelessWidget {
  const _TitleBlock({required this.titleSize, required this.avatarSize});

  final double titleSize;
  final double avatarSize;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        GemAvatar(size: avatarSize),
        const SizedBox(height: 2),
        ShaderMask(
          blendMode: BlendMode.srcIn,
          shaderCallback: (rect) => const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFFFFF7DC),
              Color(0xFFFFD166),
              Color(0xFFE39B1C),
            ],
            stops: [0.1, 0.55, 1.0],
          ).createShader(rect),
          child: Text(
            '钻石迷情',
            maxLines: 1,
            style: TextStyle(
              fontSize: titleSize,
              fontWeight: FontWeight.w900,
              letterSpacing: titleSize * 0.12,
              height: 1.25,
              color: Colors.white,
              shadows: const [
                Shadow(color: Color(0xCC6D28D9), blurRadius: 20),
                Shadow(color: Color(0x88000000), offset: Offset(0, 4), blurRadius: 8),
              ],
            ),
          ),
        ),
        SizedBox(height: titleSize * 0.16),
        Text(
          'DIAMOND DREAM · 宝石三消',
          style: TextStyle(
            fontSize: (titleSize * 0.29).clamp(10.0, 14.0),
            letterSpacing: (titleSize * 0.09).clamp(2.0, 4.0),
            color: AppColors.textSoft.withValues(alpha: 0.9),
          ),
        ),
      ],
    );
  }
}

/// 星星收藏面板：数量、进度条、已解锁关数。
class _StarPanel extends StatelessWidget {
  const _StarPanel({required this.width, required this.store});

  final double width;
  final ProgressStore store;

  @override
  Widget build(BuildContext context) {
    final total = store.totalStars;
    final maxStars = LevelCatalog.all.length * 3;
    final unlocked = store.unlocked.clamp(1, LevelCatalog.all.length);
    final frac = maxStars == 0 ? 0.0 : (total / maxStars).clamp(0.0, 1.0);
    return SizedBox(
      width: width,
      child: GlassSurface(
        radius: 26,
        blur: 20,
        tint: const Color(0x55A855F7),
        tintBottom: const Color(0x2638BDF8),
        borderOpacity: 0.5,
        glow: const Color(0xFF8B5CF6),
        shadowOpacity: 0.3,
        padding: const EdgeInsets.fromLTRB(18, 14, 18, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                const _StarDust(size: 46),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '星星收藏',
                        style: TextStyle(
                          fontSize: 11,
                          letterSpacing: 2,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textSoft.withValues(alpha: 0.9),
                        ),
                      ),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.baseline,
                        textBaseline: TextBaseline.alphabetic,
                        children: [
                          Text(
                            '$total',
                            style: const TextStyle(
                              fontSize: 28,
                              height: 1.1,
                              fontWeight: FontWeight.w900,
                              color: AppColors.gold,
                              shadows: [
                                Shadow(color: Color(0xAAFF9E2C), blurRadius: 14),
                              ],
                            ),
                          ),
                          Text(
                            ' / $maxStars',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textSoft.withValues(alpha: 0.85),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      '已解锁',
                      style: TextStyle(
                        fontSize: 11,
                        letterSpacing: 1.5,
                        color: AppColors.textSoft.withValues(alpha: 0.8),
                      ),
                    ),
                    Text(
                      '$unlocked 关',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 12),
            _GlassProgress(fraction: frac),
          ],
        ),
      ),
    );
  }
}

/// 带金色渐变的进度条。
class _GlassProgress extends StatelessWidget {
  const _GlassProgress({required this.fraction});

  final double fraction;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: Container(
        height: 8,
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(8),
        ),
        child: TweenAnimationBuilder<double>(
          tween: Tween<double>(end: fraction),
          duration: const Duration(milliseconds: 700),
          curve: Curves.easeOutCubic,
          builder: (context, v, _) {
            return FractionallySizedBox(
              alignment: Alignment.centerLeft,
              widthFactor: v.clamp(0.0, 1.0),
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(8),
                  gradient: const LinearGradient(
                    colors: [Color(0xFFFFF1B8), Color(0xFFFFD166), Color(0xFFF59E0B)],
                  ),
                  boxShadow: const [
                    BoxShadow(color: Color(0x88FFD166), blurRadius: 10, spreadRadius: 1),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

/// 闪烁的金星小图标。
class _StarDust extends StatefulWidget {
  const _StarDust({this.size = 46});

  final double size;

  @override
  State<_StarDust> createState() => _StarDustState();
}

class _StarDustState extends State<_StarDust> with SingleTickerProviderStateMixin {
  late final AnimationController _c;

  @override
  void initState() {
    super.initState();
    _c = AnimationController(vsync: this, duration: const Duration(seconds: 3))..repeat();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: widget.size,
      height: widget.size,
      child: AnimatedBuilder(
        animation: _c,
        builder: (context, _) => CustomPaint(painter: _StarDustPainter(t: _c.value)),
      ),
    );
  }
}

class _StarDustPainter extends CustomPainter {
  const _StarDustPainter({required this.t});

  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width;
    final phase = t * math.pi * 2;
    final rot = math.sin(phase) * 0.12;

    // 大星
    final big = _fiveStar(Offset(s * 0.42, s * 0.56), s * 0.42, rot);
    canvas.drawPath(
      big,
      Paint()
        ..color = const Color(0xFFFFC94D).withValues(alpha: 0.55)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, s * 0.12),
    );
    canvas.drawPath(
      big,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFFFF8DC), Color(0xFFFFD166), Color(0xFFE39B1C)],
        ).createShader(Offset.zero & size),
    );

    // 两颗小闪光
    final tw1 = 0.55 + 0.45 * math.sin(phase * 1.3);
    final tw2 = 0.55 + 0.45 * math.sin(phase * 1.7 + 1.9);
    _sparkle(canvas, Offset(s * 0.82, s * 0.22), s * 0.17 * tw1, const Color(0xFFFFF6D8));
    _sparkle(canvas, Offset(s * 0.84, s * 0.76), s * 0.12 * tw2, const Color(0xFFFFF6D8));
  }

  @override
  bool shouldRepaint(covariant _StarDustPainter old) => old.t != t;
}

Path _fiveStar(Offset c, double r, double rot) {
  final p = Path();
  const n = 5;
  for (var i = 0; i < n * 2; i++) {
    final rad = i.isEven ? r : r * 0.45;
    final a = -math.pi / 2 + rot + i * math.pi / n;
    final o = Offset(c.dx + math.cos(a) * rad, c.dy + math.sin(a) * rad);
    if (i == 0) {
      p.moveTo(o.dx, o.dy);
    } else {
      p.lineTo(o.dx, o.dy);
    }
  }
  p.close();
  return p;
}

void _sparkle(Canvas canvas, Offset c, double r, Color color) {
  if (r <= 0.5) return;
  final path = Path()
    ..moveTo(c.dx, c.dy - r)
    ..quadraticBezierTo(c.dx + r * 0.18, c.dy - r * 0.18, c.dx + r, c.dy)
    ..quadraticBezierTo(c.dx + r * 0.18, c.dy + r * 0.18, c.dx, c.dy + r)
    ..quadraticBezierTo(c.dx - r * 0.18, c.dy + r * 0.18, c.dx - r, c.dy)
    ..quadraticBezierTo(c.dx - r * 0.18, c.dy - r * 0.18, c.dx, c.dy - r)
    ..close();
  canvas.drawPath(
    path,
    Paint()
      ..color = color
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, r * 0.1),
  );
}

class _Footer extends StatelessWidget {
  const _Footer();

  @override
  Widget build(BuildContext context) {
    return Text(
      '共 ${LevelCatalog.all.length} 关 · 10 大章节',
      style: TextStyle(
        color: AppColors.textSoft.withValues(alpha: 0.78),
        fontSize: 12,
        letterSpacing: 1,
      ),
    );
  }
}
