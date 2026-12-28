import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../game/levels.dart';
import '../../services/progress_store.dart';
import '../../theme/gem_style.dart';
import '../widgets/common.dart';
import 'game_screen.dart';

/// Chapter picker + 10-level grid for the selected chapter.
class LevelSelectScreen extends StatefulWidget {
  const LevelSelectScreen({super.key});

  @override
  State<LevelSelectScreen> createState() => _LevelSelectScreenState();
}

class _LevelSelectScreenState extends State<LevelSelectScreen> {
  late int _chapter;

  @override
  void initState() {
    super.initState();
    final unlocked = ProgressStore.instance.unlocked;
    _chapter = LevelCatalog.chapterOf(unlocked);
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

  int _chapterStars(int ch) {
    int sum = 0;
    for (int i = 0; i < 10; i++) {
      sum += ProgressStore.instance.starsOf(ch * 10 + i + 1);
    }
    return sum;
  }

  @override
  Widget build(BuildContext context) {
    final levels = LevelCatalog.all
        .where((l) => LevelCatalog.chapterOf(l.id) == _chapter)
        .toList();
    return Scaffold(
      body: Stack(
        children: [
          const Backdrop(),
          const Motes(count: 14),
          SafeArea(
            child: Column(
              children: [
                _Header(
                  total: ProgressStore.instance.totalStars,
                  onBack: () => Navigator.of(context).pop(),
                ),
                SizedBox(
                  height: 54,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: LevelCatalog.chapterNames.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 8),
                    itemBuilder: (_, i) {
                      final selected = i == _chapter;
                      final unlocked = ProgressStore.instance.unlocked > i * 10;
                      return GestureDetector(
                        onTap: () {
                          HapticFeedback.selectionClick();
                          setState(() => _chapter = i);
                        },
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 180),
                          padding: const EdgeInsets.symmetric(horizontal: 14),
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            gradient: selected
                                ? const LinearGradient(colors: [
                                    Color(0xFFFFE08A),
                                    Color(0xFFF2A93B),
                                  ])
                                : null,
                            color: selected ? null : AppColors.panel.withValues(alpha: 0.8),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: selected
                                  ? Colors.white70
                                  : AppColors.gold.withValues(alpha: unlocked ? 0.4 : 0.12),
                            ),
                          ),
                          child: Text(
                            '${i + 1}. ${LevelCatalog.chapterNames[i]}',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                              color: selected
                                  ? const Color(0xFF3B1A02)
                                  : (unlocked ? AppColors.gold : AppColors.textSoft.withValues(alpha: 0.45)),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 10),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 22),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          '第 ${_chapter + 1} 章 · ${LevelCatalog.chapterNames[_chapter]}',
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w900,
                            color: AppColors.gold,
                          ),
                        ),
                      ),
                      const Icon(Icons.star_rounded, color: AppColors.gold, size: 18),
                      const SizedBox(width: 4),
                      Text(
                        '${_chapterStars(_chapter)} / 30',
                        style: const TextStyle(color: AppColors.textSoft, fontSize: 13),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  LevelCatalog.chapterSubtitles[_chapter],
                  style: const TextStyle(color: AppColors.textSoft, fontSize: 12),
                ),
                const SizedBox(height: 14),
                Expanded(
                  child: GridView.builder(
                    padding: const EdgeInsets.fromLTRB(22, 4, 22, 24),
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 5,
                      mainAxisSpacing: 12,
                      crossAxisSpacing: 12,
                      childAspectRatio: 0.82,
                    ),
                    itemCount: levels.length,
                    itemBuilder: (_, i) => _LevelTile(
                      level: levels[i],
                      onTap: () => _open(levels[i]),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _open(LevelDef level) async {
    HapticFeedback.selectionClick();
    await Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => GameScreen(level: level),
    ));
    if (mounted) setState(() {});
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.total, required this.onBack});

  final int total;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 6, 16, 8),
      child: Row(
        children: [
          IconButton(
            onPressed: onBack,
            icon: const Icon(Icons.arrow_back_ios_new_rounded, color: AppColors.gold),
          ),
          const Text(
            '选择关卡',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w900,
              color: AppColors.gold,
              letterSpacing: 2,
            ),
          ),
          const Spacer(),
          const Icon(Icons.star_rounded, color: AppColors.gold, size: 20),
          const SizedBox(width: 4),
          Text(
            '$total',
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

class _LevelTile extends StatelessWidget {
  const _LevelTile({required this.level, required this.onTap});

  final LevelDef level;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final store = ProgressStore.instance;
    final unlocked = level.id <= store.unlocked;
    final stars = store.starsOf(level.id);
    return GestureDetector(
      onTap: unlocked ? onTap : null,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        decoration: BoxDecoration(
          gradient: unlocked
              ? const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFF3A2A7A), Color(0xFF22184F)],
                )
              : null,
          color: unlocked ? null : AppColors.panel.withValues(alpha: 0.45),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: unlocked
                ? AppColors.gold.withValues(alpha: stars > 0 ? 0.75 : 0.4)
                : Colors.white.withValues(alpha: 0.08),
          ),
          boxShadow: unlocked
              ? [
                  BoxShadow(
                    color: const Color(0xFF8B5CF6).withValues(alpha: 0.18),
                    blurRadius: 10,
                  ),
                ]
              : null,
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (unlocked)
              Text(
                '${level.id}',
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                  color: Colors.white,
                ),
              )
            else
              const Icon(Icons.lock_rounded, color: AppColors.textSoft, size: 20),
            const SizedBox(height: 4),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(3, (i) {
                final filled = i < stars;
                return Icon(
                  filled ? Icons.star_rounded : Icons.star_border_rounded,
                  size: 11,
                  color: filled
                      ? AppColors.gold
                      : AppColors.textSoft.withValues(alpha: 0.4),
                );
              }),
            ),
          ],
        ),
      ),
    );
  }
}
