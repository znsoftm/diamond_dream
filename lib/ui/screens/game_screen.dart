import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../game/game_controller.dart';
import '../../game/levels.dart';
import '../../services/progress_store.dart';
import '../../theme/gem_style.dart';
import '../widgets/board_view.dart';
import '../widgets/common.dart';

/// One playable level: HUD, goals bar, board and result overlay.
class GameScreen extends StatefulWidget {
  const GameScreen({super.key, required this.level});

  final LevelDef level;

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> with TickerProviderStateMixin {
  late GameController _controller;
  bool _recorded = false;

  @override
  void initState() {
    super.initState();
    _controller = GameController(vsync: this, level: widget.level);
    _controller.addListener(_onChanged);
  }

  @override
  void dispose() {
    _controller.removeListener(_onChanged);
    _controller.dispose();
    super.dispose();
  }

  void _onChanged() {
    if (!_recorded && _controller.status != GameStatus.playing) {
      _recorded = true;
      ProgressStore.instance.recordResult(widget.level.id, _controller.stars);
      HapticFeedback.mediumImpact();
    }
    if (mounted) setState(() {});
  }

  void _restart() {
    HapticFeedback.selectionClick();
    setState(() {
      _recorded = false;
    });
    _controller.restart();
  }

  List<Widget> _toolButtons(GameController c) => [
        _ToolButton(
          icon: Icons.lightbulb_rounded,
          label: '提示',
          onTap: c.busy ? null : c.showHint,
        ),
        _ToolButton(
          icon: Icons.shuffle_rounded,
          label: '洗牌 ${c.shuffles}',
          onTap: c.busy ? null : c.shuffleNow,
        ),
        _ToolButton(
          icon: Icons.replay_rounded,
          label: '重来',
          onTap: _restart,
        ),
      ];

  @override
  Widget build(BuildContext context) {
    final c = _controller;
    final level = widget.level;
    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          const Backdrop(),
          const Motes(count: 12),
          SafeArea(
            child: LayoutBuilder(
              builder: (context, box) {
                final tools = _toolButtons(c);
                final landscape = box.maxWidth > box.maxHeight;
                if (landscape) {
                  final sideWidth =
                      (box.maxWidth * 0.32).clamp(230.0, 330.0).toDouble();
                  return Row(
                    children: [
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(10, 6, 4, 10),
                          child: Center(child: BoardView(controller: c)),
                        ),
                      ),
                      SizedBox(
                        width: sideWidth,
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(4, 2, 10, 8),
                          child: Column(
                            children: [
                              _TopBar(
                                level: level,
                                onBack: () => Navigator.of(context).pop(),
                                onRestart: _restart,
                              ),
                              _ScorePanel(controller: c),
                              const SizedBox(height: 4),
                              _GoalsBar(controller: c),
                              Expanded(
                                child: SingleChildScrollView(
                                  padding: const EdgeInsets.only(top: 10),
                                  child: Wrap(
                                    spacing: 10,
                                    runSpacing: 8,
                                    alignment: WrapAlignment.center,
                                    children: tools,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  );
                }
                return Column(
                  children: [
                    _TopBar(
                      level: level,
                      onBack: () => Navigator.of(context).pop(),
                      onRestart: _restart,
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 18),
                      child: _ScorePanel(controller: c),
                    ),
                    const SizedBox(height: 8),
                    _GoalsBar(controller: c),
                    const SizedBox(height: 6),
                    Expanded(
                      child: Center(
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: BoardView(controller: c),
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(22, 0, 22, 14),
                      child: Row(
                        children: [
                          tools[0],
                          const SizedBox(width: 12),
                          tools[1],
                          const Spacer(),
                          tools[2],
                        ],
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
          if (c.status != GameStatus.playing)
            _ResultOverlay(
              controller: c,
              level: level,
              onReplay: _restart,
              onNext: level.id < LevelCatalog.all.length
                  ? () {
                      Navigator.of(context).pushReplacement(
                        MaterialPageRoute<void>(
                          builder: (_) =>
                              GameScreen(level: LevelCatalog.byId(level.id + 1)),
                        ),
                      );
                    }
                  : null,
              onExit: () => Navigator.of(context).pop(),
            ),
        ],
      ),
    );
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar({
    required this.level,
    required this.onBack,
    required this.onRestart,
  });

  final LevelDef level;
  final VoidCallback onBack;
  final VoidCallback onRestart;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 4, 8, 4),
      child: Row(
        children: [
          IconButton(
            onPressed: onBack,
            icon: const Icon(Icons.arrow_back_ios_new_rounded,
                color: AppColors.gold),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '第 ${level.id} 关',
                  style: const TextStyle(
                    color: AppColors.gold,
                    fontSize: 17,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                Text(
                  level.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: AppColors.textSoft, fontSize: 11),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: onRestart,
            icon: const Icon(Icons.refresh_rounded, color: AppColors.textSoft),
          ),
        ],
      ),
    );
  }
}

class _ScorePanel extends StatelessWidget {
  const _ScorePanel({required this.controller});

  final GameController controller;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    final goal = c.level.scoreGoal.toDouble();
    final prog = (c.score / goal).clamp(0.0, 1.0);
    final s2 = (c.level.star2 / goal).clamp(0.0, 1.0);
    final s3 = (c.level.star3 / goal).clamp(0.0, 1.0);
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
      decoration: BoxDecoration(
        color: AppColors.panel.withValues(alpha: 0.9),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.gold.withValues(alpha: 0.25)),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 58,
            height: 58,
            child: Stack(
              alignment: Alignment.center,
              children: [
                SizedBox(
                  width: 52,
                  height: 52,
                  child: CircularProgressIndicator(
                    value: c.movesLeft > 0
                        ? (c.movesLeft / c.level.moves).clamp(0.0, 1.0)
                        : 0,
                    strokeWidth: 5,
                    backgroundColor: Colors.white12,
                    color: c.movesLeft <= 3
                        ? const Color(0xFFFF6B6B)
                        : AppColors.gold,
                  ),
                ),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '${c.movesLeft}',
                      style: TextStyle(
                        fontSize: 20,
                        height: 1.0,
                        fontWeight: FontWeight.w900,
                        color: c.movesLeft <= 3
                            ? const Color(0xFFFF8A8A)
                            : Colors.white,
                      ),
                    ),
                    const Text(
                      '步数',
                      style: TextStyle(fontSize: 9, color: AppColors.textSoft),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Text(
                      '分数',
                      style: TextStyle(color: AppColors.textSoft, fontSize: 11),
                    ),
                    const Spacer(),
                    Text(
                      '${c.score} / ${c.level.scoreGoal}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                LayoutBuilder(builder: (_, box) {
                  return Stack(
                    clipBehavior: Clip.none,
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: Container(height: 10, color: Colors.white12),
                      ),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: Container(
                          height: 10,
                          width: box.maxWidth * prog,
                          decoration: const BoxDecoration(
                            gradient: LinearGradient(colors: [
                              Color(0xFF8B5CF6),
                              Color(0xFFFFD166),
                            ]),
                          ),
                        ),
                      ),
                      for (final pos in [s2, s3])
                        Positioned(
                          left: (box.maxWidth * pos - 7)
                              .clamp(0.0, box.maxWidth - 14),
                          top: -2,
                          child: const Icon(
                            Icons.star_rounded,
                            size: 14,
                            color: AppColors.gold,
                          ),
                        ),
                    ],
                  );
                }),
                const SizedBox(height: 6),
                if (c.bestCombo > 1)
                  Text(
                    '最高连击 ×${c.bestCombo}',
                    style: const TextStyle(
                      color: AppColors.gold,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _GoalsBar extends StatelessWidget {
  const _GoalsBar({required this.controller});

  final GameController controller;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    final level = c.level;
    final items = <Widget>[];

    items.add(_GoalChip(
      icon: Icons.emoji_events_rounded,
      color: AppColors.gold,
      label: '${c.score}/${level.scoreGoal}',
      done: c.scoreGoalDone,
    ));
    for (final e in level.collect.entries) {
      final got = c.collected[e.key] ?? 0;
      items.add(_GoalChip(
        icon: Icons.diamond_rounded,
        color: GemStyles.of(e.key).base,
        label: '$got/${e.value}',
        done: got >= e.value,
      ));
    }
    if (level.hasIce) {
      items.add(_GoalChip(
        icon: Icons.ac_unit_rounded,
        color: const Color(0xFF7DD3FC),
        label: '${c.iceLeft}/${level.iceGoal}',
        done: c.iceLeft <= 0,
      ));
    }

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 4),
      child: Row(
        children: [
          for (int i = 0; i < items.length; i++) ...[
            if (i > 0) const SizedBox(width: 8),
            items[i],
          ],
        ],
      ),
    );
  }
}

class _GoalChip extends StatelessWidget {
  const _GoalChip({
    required this.icon,
    required this.color,
    required this.label,
    required this.done,
  });

  final IconData icon;
  final Color color;
  final String label;
  final bool done;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: done
            ? const Color(0xFF1F7A4C).withValues(alpha: 0.45)
            : AppColors.panel.withValues(alpha: 0.85),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: done ? const Color(0xFF4ADE80) : color.withValues(alpha: 0.45),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(done ? Icons.check_rounded : icon,
              size: 15, color: done ? const Color(0xFF4ADE80) : color),
          const SizedBox(width: 5),
          Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w800,
              color: Colors.white,
            ),
          ),
        ],
      ),
    );
  }
}

class _ToolButton extends StatelessWidget {
  const _ToolButton({required this.icon, required this.label, this.onTap});

  final IconData icon;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;
    return GestureDetector(
      onTap: onTap,
      child: Opacity(
        opacity: enabled ? 1 : 0.4,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          decoration: BoxDecoration(
            color: AppColors.panelLight,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: AppColors.gold.withValues(alpha: 0.35)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 17, color: AppColors.gold),
              const SizedBox(width: 6),
              Text(
                label,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: AppColors.gold,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ResultOverlay extends StatelessWidget {
  const _ResultOverlay({
    required this.controller,
    required this.level,
    required this.onReplay,
    required this.onNext,
    required this.onExit,
  });

  final GameController controller;
  final LevelDef level;
  final VoidCallback onReplay;
  final VoidCallback? onNext;
  final VoidCallback onExit;

  @override
  Widget build(BuildContext context) {
    final won = controller.status == GameStatus.won;
    final stars = controller.stars;
    return Positioned.fill(
      child: ColoredBox(
        color: const Color(0xB8060318),
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Container(
            margin: const EdgeInsets.symmetric(horizontal: 34),
            padding: const EdgeInsets.fromLTRB(22, 24, 22, 20),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0xFF33246E), Color(0xFF1A1142)],
              ),
              borderRadius: BorderRadius.circular(26),
              border: Border.all(
                  color: AppColors.gold.withValues(alpha: 0.55), width: 1.5),
              boxShadow: const [
                BoxShadow(color: Color(0xAA8B5CF6), blurRadius: 34),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  won ? '关卡完成' : '步数用完',
                  style: const TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.w900,
                    color: AppColors.gold,
                    letterSpacing: 2,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  won ? '第 ${level.id} 关 · ${level.name}' : '再试一次，你可以的',
                  style: const TextStyle(color: AppColors.textSoft, fontSize: 13),
                ),
                const SizedBox(height: 18),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(3, (i) {
                    final on = i < stars;
                    return Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      child: Icon(
                        on ? Icons.star_rounded : Icons.star_border_rounded,
                        size: 44,
                        color: on
                            ? AppColors.gold
                            : AppColors.textSoft.withValues(alpha: 0.45),
                      ),
                    );
                  }),
                ),
                const SizedBox(height: 16),
                _ResultRow(label: '得分', value: '${controller.score}'),
                _ResultRow(label: '目标', value: '${level.scoreGoal}'),
                _ResultRow(label: '最高连击', value: '×${controller.bestCombo}'),
                const SizedBox(height: 18),
                if (won)
                  GoldButton(
                    label: onNext != null ? '下一关' : '返回章节',
                    width: 230,
                    height: 54,
                    fontSize: 19,
                    onTap: onNext ?? onExit,
                  )
                else
                  GoldButton(
                    label: '再来一次',
                    width: 230,
                    height: 54,
                    fontSize: 19,
                    onTap: onReplay,
                  ),
                const SizedBox(height: 10),
                TextButton(
                  onPressed: onExit,
                  child: const Text(
                    '返回关卡列表',
                    style: TextStyle(color: AppColors.textSoft, fontSize: 13),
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

class _ResultRow extends StatelessWidget {
  const _ResultRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Text(label,
              style: const TextStyle(color: AppColors.textSoft, fontSize: 13)),
          const Spacer(),
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 14,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}
