import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../game/levels.dart';
import '../../services/progress_store.dart';
import '../../theme/gem_style.dart';
import '../widgets/common.dart';
import 'game_screen.dart';

/// Level picker: every chapter's 10 levels in one vertical scroll,
/// with the chapter tabs on top used as jump shortcuts.
class LevelSelectScreen extends StatefulWidget {
  const LevelSelectScreen({super.key});

  @override
  State<LevelSelectScreen> createState() => _LevelSelectScreenState();
}

class _LevelSelectScreenState extends State<LevelSelectScreen> {
  final ScrollController _scroll = ScrollController();
  final ScrollController _tabScroll = ScrollController();
  final GlobalKey _listKey = GlobalKey();
  final List<GlobalKey> _sectionKeys = List.generate(
    LevelCatalog.chapterNames.length,
    (_) => GlobalKey(),
  );
  final List<GlobalKey> _tabKeys = List.generate(
    LevelCatalog.chapterNames.length,
    (_) => GlobalKey(),
  );
  late int _chapter;
  bool _jumping = false;

  @override
  void initState() {
    super.initState();
    _chapter = LevelCatalog.chapterOf(ProgressStore.instance.unlocked);
    ProgressStore.instance.addListener(_refresh);
    _scroll.addListener(_syncChapterFromScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _jumpToSection(_chapter, animate: false);
      _revealTab(_chapter, animate: false);
    });
  }

  @override
  void dispose() {
    ProgressStore.instance.removeListener(_refresh);
    _scroll.removeListener(_syncChapterFromScroll);
    _scroll.dispose();
    _tabScroll.dispose();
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

  /// Scrolls the vertical list so chapter [ch] sits at the top of the viewport.
  void _jumpToSection(int ch, {bool animate = true}) {
    final ctx = _sectionKeys[ch].currentContext;
    if (ctx == null) return;
    _jumping = true;
    final Future<void> done = Scrollable.ensureVisible(
      ctx,
      alignment: 0.0,
      duration: animate ? const Duration(milliseconds: 320) : Duration.zero,
      curve: Curves.easeOutCubic,
    );
    done.whenComplete(() {
      if (!mounted) return;
      _jumping = false;
      // The last chapters cannot always reach the very top; keep the label
      // in sync with whatever is actually on top now.
      _syncChapterFromScroll();
    });
  }

  void _revealTab(int ch, {bool animate = true}) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final ctx = _tabKeys[ch].currentContext;
      if (ctx == null) return;
      Scrollable.ensureVisible(
        ctx,
        alignment: 0.5,
        duration: animate ? const Duration(milliseconds: 220) : Duration.zero,
        curve: Curves.easeOut,
      );
    });
  }

  void _selectChapter(int ch) {
    HapticFeedback.selectionClick();
    setState(() => _chapter = ch);
    _jumpToSection(ch);
    _revealTab(ch);
  }

  void _syncChapterFromScroll() {
    if (_jumping || !mounted) return;
    final listBox = _listKey.currentContext?.findRenderObject() as RenderBox?;
    if (listBox == null || !listBox.attached) return;
    final top = listBox.localToGlobal(Offset.zero).dy;
    int best = _chapter;
    double bestDist = double.infinity;
    for (int ch = 0; ch < _sectionKeys.length; ch++) {
      final box = _sectionKeys[ch].currentContext?.findRenderObject() as RenderBox?;
      if (box == null || !box.attached) continue;
      final dy = (box.localToGlobal(Offset.zero).dy - top).abs();
      if (dy < bestDist) {
        bestDist = dy;
        best = ch;
      }
    }
    if (best != _chapter) {
      setState(() => _chapter = best);
      _revealTab(best);
    }
  }

  @override
  Widget build(BuildContext context) {
    final names = LevelCatalog.chapterNames;
    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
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
                    controller: _tabScroll,
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: names.length,
                    separatorBuilder: (context, i) => const SizedBox(width: 8),
                    itemBuilder: (_, i) => _buildTab(i),
                  ),
                ),
                const SizedBox(height: 4),
                Expanded(
                  child: SingleChildScrollView(
                    key: _listKey,
                    controller: _scroll,
                    padding: const EdgeInsets.fromLTRB(22, 4, 22, 28),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (int ch = 0; ch < names.length; ch++) _buildChapterSection(ch),
                      ],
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

  Widget _buildTab(int i) {
    final selected = i == _chapter;
    final started = ProgressStore.instance.unlocked > i * 10;
    return GestureDetector(
      key: _tabKeys[i],
      onTap: () => _selectChapter(i),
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
          color: selected ? null : AppColors.panel.withValues(alpha: 0.9),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: selected
                ? Colors.white70
                : AppColors.gold.withValues(alpha: started ? 0.4 : 0.2),
          ),
        ),
        child: Text(
          '${i + 1}. ${LevelCatalog.chapterNames[i]}',
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w800,
            color: selected
                ? const Color(0xFF3B1A02)
                : (started ? AppColors.gold : AppColors.textSoft.withValues(alpha: 0.85)),
          ),
        ),
      ),
    );
  }

  Widget _buildChapterSection(int ch) {
    final levels = LevelCatalog.all
        .where((l) => LevelCatalog.chapterOf(l.id) == ch)
        .toList();
    final active = ch == _chapter;
    return Column(
      key: _sectionKeys[ch],
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 14),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  '第 ${ch + 1} 章 · ${LevelCatalog.chapterNames[ch]}',
                  style: TextStyle(
                    fontSize: active ? 18 : 16,
                    fontWeight: FontWeight.w900,
                    color: active ? AppColors.gold : AppColors.textSoft,
                  ),
                ),
              ),
              const Icon(Icons.star_rounded, color: AppColors.gold, size: 18),
              const SizedBox(width: 4),
              Text(
                '${_chapterStars(ch)} / 30',
                style: const TextStyle(color: AppColors.textSoft, fontSize: 13),
              ),
            ],
          ),
        ),
        const SizedBox(height: 2),
        Text(
          LevelCatalog.chapterSubtitles[ch],
          style: const TextStyle(color: AppColors.textSoft, fontSize: 12),
        ),
        const SizedBox(height: 10),
        LayoutBuilder(
          builder: (context, constraints) {
            // Tiles stay phone-sized no matter how wide the window is: on a
            // landscape screen the old fixed 5 columns produced ~150 dp bricks
            // with a tiny number in the middle. More columns keep the tile
            // small and let the number/stars grow with it.
            const spacing = 10.0;
            final width = constraints.maxWidth;
            final cols =
                ((width + spacing) / (58 + spacing)).floor().clamp(5, 10);
            final tileW = (width - spacing * (cols - 1)) / cols;
            return GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              padding: EdgeInsets.zero,
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: cols,
                mainAxisSpacing: spacing,
                crossAxisSpacing: spacing,
                childAspectRatio: 0.88,
              ),
              itemCount: levels.length,
              itemBuilder: (_, i) => _LevelTile(
                level: levels[i],
                width: tileW,
                onTap: () => _open(levels[i]),
              ),
            );
          },
        ),
        const SizedBox(height: 6),
      ],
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
  const _LevelTile({required this.level, required this.onTap, this.width = 62});

  final LevelDef level;
  final VoidCallback onTap;
  final double width;

  @override
  Widget build(BuildContext context) {
    final store = ProgressStore.instance;
    final unlocked = level.id <= store.unlocked;
    final stars = store.starsOf(level.id);
    final scale = (width / 62).clamp(0.8, 1.7);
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
              : const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFF2A2158), Color(0xFF1E1744)],
                ),
          borderRadius: BorderRadius.circular((14 * scale).clamp(10.0, 20.0)),
          border: Border.all(
            color: unlocked
                ? AppColors.gold.withValues(alpha: stars > 0 ? 0.75 : 0.4)
                : Colors.white.withValues(alpha: 0.22),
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
                style: TextStyle(
                  fontSize: 26 * scale,
                  fontWeight: FontWeight.w900,
                  color: Colors.white,
                ),
              )
            else
              Icon(
                Icons.lock_rounded,
                color: AppColors.textSoft.withValues(alpha: 0.75),
                size: 20 * scale,
              ),
            const SizedBox(height: 4),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(3, (i) {
                final filled = i < stars;
                return Icon(
                  filled ? Icons.star_rounded : Icons.star_border_rounded,
                  size: 14 * scale,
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
