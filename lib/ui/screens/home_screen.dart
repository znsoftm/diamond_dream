import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../game/levels.dart';
import '../../services/audio_service.dart';
import '../../services/progress_store.dart';
import '../../theme/gem_style.dart';
import '../widgets/common.dart';
import '../widgets/update_dialog.dart';
import 'backdrop_screen.dart';
import 'level_select_screen.dart';

/// Title screen: logo, total stars, play / sound toggles.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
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

  @override
  Widget build(BuildContext context) {
    final store = ProgressStore.instance;
    final audio = AudioService.instance;
    final total = store.totalStars;
    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          const Backdrop(),
          const Motes(count: 24),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Column(
                children: [
                  const Spacer(flex: 3),
                  Text(
                    '钻石迷情',
                    style: TextStyle(
                      fontSize: 54,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 8,
                      color: AppColors.gold,
                      shadows: const [
                        Shadow(color: Color(0xAA8B5CF6), blurRadius: 24),
                        Shadow(color: Color(0x66000000), offset: Offset(0, 4)),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'DIAMOND DREAM · 宝石三消',
                    style: TextStyle(
                      fontSize: 13,
                      letterSpacing: 4,
                      color: AppColors.textSoft.withValues(alpha: 0.85),
                    ),
                  ),
                  const SizedBox(height: 26),
                  _StarBadge(total: total),
                  const Spacer(flex: 3),
                  GoldButton(
                    label: '开始游戏',
                    icon: Icons.play_arrow_rounded,
                    width: 270,
                    height: 68,
                    fontSize: 24,
                    onTap: () {
                      HapticFeedback.selectionClick();
                      Navigator.of(context).push(MaterialPageRoute<void>(
                        builder: (_) => const LevelSelectScreen(),
                      ));
                    },
                  ),
                  const SizedBox(height: 22),
                  Wrap(
                    alignment: WrapAlignment.center,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 12,
                    runSpacing: 10,
                    children: [
                      _NavChip(
                        icon: Icons.palette_rounded,
                        label: '背景皮肤',
                        onTap: () {
                          HapticFeedback.selectionClick();
                          Navigator.of(context).push(MaterialPageRoute<void>(
                            builder: (_) => const BackdropScreen(),
                          ));
                        },
                      ),
                      _NavChip(
                        icon: Icons.system_update_rounded,
                        label: '检查更新',
                        onTap: () {
                          HapticFeedback.selectionClick();
                          UpdateDialog.show(context);
                        },
                      ),
                      _ToggleChip(
                        icon: audio.soundOn ? Icons.volume_up_rounded : Icons.volume_off_rounded,
                        label: '音效',
                        on: audio.soundOn,
                        onTap: () {
                          setState(() => audio.soundOn = !audio.soundOn);
                        },
                      ),
                      _ToggleChip(
                        icon: audio.musicOn ? Icons.music_note_rounded : Icons.music_off_rounded,
                        label: '音乐',
                        on: audio.musicOn,
                        onTap: () {
                          setState(() {
                            audio.musicOn = !audio.musicOn;
                            if (audio.musicOn) {
                              audio.startMusic();
                            } else {
                              audio.stopMusic();
                            }
                          });
                        },
                      ),
                    ],
                  ),
                  const Spacer(flex: 2),
                  Text(
                    '共 ${LevelCatalog.all.length} 关 · 10 大章节',
                    style: const TextStyle(color: AppColors.textSoft, fontSize: 12),
                  ),
                  const SizedBox(height: 12),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StarBadge extends StatelessWidget {
  const _StarBadge({required this.total});

  final int total;

  @override
  Widget build(BuildContext context) {
    final maxStars = LevelCatalog.all.length * 3;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.panel.withValues(alpha: 0.8),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.gold.withValues(alpha: 0.35)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.star_rounded, color: AppColors.gold, size: 22),
          const SizedBox(width: 6),
          Text(
            '$total / $maxStars',
            style: const TextStyle(
              color: AppColors.gold,
              fontWeight: FontWeight.w800,
              fontSize: 16,
            ),
          ),
        ],
      ),
    );
  }
}

/// A chip that navigates somewhere (looks like the toggles).
class _NavChip extends StatelessWidget {
  const _NavChip({required this.icon, required this.label, required this.onTap});

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: AppColors.panel.withValues(alpha: 0.55),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.gold.withValues(alpha: 0.35)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 18, color: AppColors.gold),
            const SizedBox(width: 6),
            Text(
              label,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: AppColors.gold,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ToggleChip extends StatelessWidget {
  const _ToggleChip({
    required this.icon,
    required this.label,
    required this.on,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool on;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: on ? AppColors.panelLight : AppColors.panel.withValues(alpha: 0.55),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: on ? AppColors.gold.withValues(alpha: 0.6) : Colors.white24,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 18, color: on ? AppColors.gold : AppColors.textSoft),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: on ? AppColors.gold : AppColors.textSoft,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
