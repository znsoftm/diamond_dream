import 'dart:math' as math;
import '../models/gem.dart';

/// Layout of ice blocks on the board.
enum IceLayout { none, frost, frostDeep, quilt, corners, checker, core, pillars }

/// Layout of blocked cells on the board.
enum HoleLayout { none, notched, donut, pillars, corners }

class LevelDef {
  final int id;
  final String name;
  final List<GemType> palette;
  final int moves;
  final int scoreGoal;
  final int star2;
  final int star3;
  final Map<GemType, int> collect;
  final int iceGoal;
  final List<List<int>> ice;
  final List<List<bool>> hole;

  const LevelDef({
    required this.id,
    required this.name,
    required this.palette,
    required this.moves,
    required this.scoreGoal,
    required this.star2,
    required this.star3,
    required this.collect,
    required this.iceGoal,
    required this.ice,
    required this.hole,
  });

  int starsFor(int score, {required bool won}) {
    if (!won) return 0;
    if (score >= star3) return 3;
    if (score >= star2) return 2;
    return 1;
  }

  bool get hasIce => iceGoal > 0;
  bool get hasCollect => collect.isNotEmpty;
}

class LevelCatalog {
  static const chapterNames = <String>[
    '初识宝石',
    '矿洞深处',
    '水晶迷宫',
    '熔岩之心',
    '冰川秘境',
    '星空回廊',
    '黄金宝库',
    '幻彩殿堂',
    '王冠之上',
    '钻石之巅',
  ];

  static const chapterSubtitles = <String>[
    '轻轻一指，点亮三连',
    '矿灯昏黄，宝石闪烁',
    '折射的光，路在何方',
    '炙热之地，谨慎落子',
    '霜雪封尘，破冰前行',
    '银河倾泻，步步生辉',
    '金碧辉煌，考验眼力',
    '万花筒般的眩目挑战',
    '冠冕之下，皆是试炼',
    '传说中的终极宝石',
  ];

  static final List<LevelDef> all = _build();

  static LevelDef byId(int id) =>
      all[(id - 1).clamp(0, all.length - 1)];

  static int chapterOf(int id) => ((id - 1) ~/ 10).clamp(0, 9);

  static List<LevelDef> _build() {
    final out = <LevelDef>[];
    for (int id = 1; id <= 100; id++) {
      out.add(_buildOne(id));
    }
    return out;
  }

  static LevelDef _buildOne(int id) {
    final rng = math.Random(id * 7919 + 13);
    final t = (id - 1) / 99.0; // 0..1 difficulty ramp

    // palette grows from 5 to 7 gem types
    int paletteSize = 5;
    if (id > 18) paletteSize = 6;
    if (id > 52) paletteSize = 7;
    final palette = GemType.values.sublist(0, paletteSize);

    // moves shrink from 30 to 18
    final moves = (30 - (t * 12)).round();

    final holes = _buildHoles(id, rng);
    final iceInfo = _buildIce(id, rng, holes);
    final ice = iceInfo.$1;
    final iceGoal = iceInfo.$2;

    int scoreGoal = ((1500 + id * 360 + (id % 5) * 120) / 50).round() * 50;
    final collect = <GemType, int>{};

    // goal archetypes
    final archetype = _archetype(id, holes, iceGoal);
    if (archetype == 'collect' || archetype == 'mix') {
      final n = id > 40 ? 2 : 1;
      for (int i = 0; i < n; i++) {
        final type = palette[rng.nextInt(palette.length)];
        collect[type] = (collect[type] ?? 0) + 14 + (t * 18).round() + i * 4;
      }
    }
    if (archetype == 'ice') {
      scoreGoal = (scoreGoal * 0.9 / 50).round() * 50;
    }
    if (archetype == 'score') {
      // score only goals are slightly higher
      scoreGoal = (scoreGoal * 1.15 / 50).round() * 50;
    }
    if (archetype == 'collect') {
      // collecting gems naturally scores less, soften the score bar
      scoreGoal = (scoreGoal * 0.8 / 50).round() * 50;
    }

    final star2 = (scoreGoal * 1.3 / 50).round() * 50;
    final star3 = (scoreGoal * 1.65 / 50).round() * 50;

    const names = <String>[
      '启程', '三连初体验', '闪烁的矿灯', '宝石学徒', '矿洞回响',
      '水晶碎片', '折射之路', '冰封的宝藏', '连击舞曲', '第一道光芒',
      '深层矿脉', '暗河涌动', '碎石迷宫', '沉睡的巨岩', '矿工之锤',
      '琥珀之光', '避开裂隙', '连环矿车', '深层之心', '矿洞终章',
      '镜面回廊', '水晶折角', '幻影连消', '折光锁阵', '迷宫之心',
      '棱光陷阱', '宝石乱流', '逐步深入', '光之迷宫', '迷宫终章',
      '熔岩脉搏', '炙热之石', '火色连锁', '炙烤棋盘', '火山灰烬',
      '熔金瀑布', '烈焰考验', '岩浆之心', '焦黑边缘', '熔炉巅峰',
      '初雪', '冰裂纹', '霜花秘境', '冻结的湖', '寒风呼啸',
      '冰川裂隙', '极光之舞', '冰晶王座', '雪原回响', '永冻之地',
      '星尘入口', '银河涟漪', '流星轨迹', '星云连锁', '轨道交响',
      '恒星之心', '星座谜题', '宇宙回廊', '黑洞边缘', '星海尽头',
      '金粉洒落', '金币叮当', '金色齿轮', '宝藏守护', '金库密码',
      '黄金之眼', '璀璨宝箱', '鎏金阶梯', '黄金谜局', '宝库深处',
      '万花筒', '彩虹光谱', '幻彩漩涡', '镜花水月', '棱镜之舞',
      '彩光乱流', '幻象叠影', '色彩迷宫', '眩目华章', '幻彩王座',
      '冠冕试炼', '王冠宝石', '加冕前夜', '王者之证', '宝石权杖',
      '王座守护', '回响之冠', '至高三连', '王冠裂痕', '冠冕之上',
      '钻石初现', '钻石迷情', '终极连锁', '星耀钻石', '永恒之钻',
      '璀璨终章', '传说宝石', '完美三连', '巅峰对决', '钻石之巅',
    ];

    return LevelDef(
      id: id,
      name: names[(id - 1).clamp(0, 99)],
      palette: palette,
      moves: moves,
      scoreGoal: scoreGoal,
      star2: star2,
      star3: star3,
      collect: collect,
      iceGoal: iceGoal,
      ice: ice,
      hole: holes,
    );
  }

  static String _archetype(int id, List<List<bool>> holes, int iceGoal) {
    if (id <= 3) return id == 3 ? 'collect' : 'score';
    if (iceGoal > 0 && holes.any((r) => r.any((h) => h))) return 'mix';
    if (iceGoal > 0) return id % 3 == 0 ? 'mix' : 'ice';
    if (id % 4 == 1) return 'score';
    if (id % 4 == 2) return 'collect';
    if (id % 4 == 3) return 'score';
    return 'collect';
  }

  static List<List<bool>> _emptyGrid() =>
      List<List<bool>>.generate(8, (_) => List<bool>.filled(8, false));

  static List<List<bool>> _buildHoles(int id, math.Random rng) {
    final g = _emptyGrid();
    if (id < 22) return g;
    HoleLayout layout = HoleLayout.none;
    // deterministic variety for later levels
    final pick = (id * 31 + id ~/ 10) % 10;
    if (id < 45) {
      if (pick < 4) layout = HoleLayout.notched;
    } else if (id < 75) {
      if (pick < 3) layout = HoleLayout.notched;
      if (pick >= 3 && pick < 6) layout = HoleLayout.donut;
    } else {
      if (pick < 2) layout = HoleLayout.notched;
      if (pick >= 2 && pick < 4) layout = HoleLayout.donut;
      if (pick >= 4 && pick < 7) layout = HoleLayout.pillars;
      if (pick >= 7) layout = HoleLayout.corners;
    }
    switch (layout) {
      case HoleLayout.none:
        break;
      case HoleLayout.notched:
        g[0][0] = true;
        g[0][1] = true;
        g[1][0] = true;
        g[7][7] = true;
        g[7][6] = true;
        g[6][7] = true;
        break;
      case HoleLayout.donut:
        g[3][3] = true;
        g[3][4] = true;
        g[4][3] = true;
        g[4][4] = true;
        break;
      case HoleLayout.pillars:
        for (int r = 2; r <= 5; r++) {
          g[r][2] = true;
          g[r][5] = true;
        }
        break;
      case HoleLayout.corners:
        g[0][0] = true;
        g[0][1] = true;
        g[0][6] = true;
        g[0][7] = true;
        g[7][2] = true;
        g[7][3] = true;
        g[7][4] = true;
        g[7][5] = true;
        break;
    }
    return g;
  }

  static (List<List<int>>, int) _buildIce(
      int id, math.Random rng, List<List<bool>> holes) {
    final grid = List<List<int>>.generate(8, (_) => List<int>.filled(8, 0));
    if (id < 8 || id == 9) return (grid, 0);
    IceLayout layout = IceLayout.frost;
    final pick = (id * 17 + 3) % 12;
    if (id < 20) {
      layout = pick < 6 ? IceLayout.frost : IceLayout.frostDeep;
    } else if (id < 40) {
      if (pick < 3) layout = IceLayout.frost;
      if (pick >= 3 && pick < 6) layout = IceLayout.frostDeep;
      if (pick >= 6 && pick < 9) layout = IceLayout.quilt;
      if (pick >= 9) layout = IceLayout.corners;
    } else if (id < 70) {
      if (pick < 2) layout = IceLayout.frostDeep;
      if (pick >= 2 && pick < 5) layout = IceLayout.quilt;
      if (pick >= 5 && pick < 7) layout = IceLayout.corners;
      if (pick >= 7 && pick < 9) layout = IceLayout.checker;
      if (pick >= 9) layout = IceLayout.core;
    } else {
      if (pick < 2) layout = IceLayout.quilt;
      if (pick >= 2 && pick < 4) layout = IceLayout.checker;
      if (pick >= 4 && pick < 6) layout = IceLayout.core;
      if (pick >= 6 && pick < 9) layout = IceLayout.pillars;
      if (pick >= 9) layout = IceLayout.frostDeep;
    }

    void set(int r, int c, int layers) {
      if (r < 0 || r > 7 || c < 0 || c > 7) return;
      if (holes[r][c]) return;
      grid[r][c] = layers;
    }

    void scatter(int count, int layers) {
      int placed = 0;
      int guard = 0;
      while (placed < count && guard < 200) {
        guard++;
        final r = rng.nextInt(8), c = rng.nextInt(8);
        if (holes[r][c] || grid[r][c] > 0) continue;
        // only cells in the lower 6 rows so they get touched often
        if (r < 2) continue;
        grid[r][c] = layers;
        placed++;
      }
    }

    switch (layout) {
      case IceLayout.none:
        return (grid, 0);
      case IceLayout.frost:
        scatter(5 + (id ~/ 8).clamp(0, 6), 1);
        break;
      case IceLayout.frostDeep:
        scatter(5 + (id ~/ 9).clamp(0, 5), 1);
        // promote a couple to 2 layers
        final layered = (id / 30).round().clamp(1, 4);
        int n = 0;
        for (int r = 0; r < 8 && n < layered; r++) {
          for (int c = 0; c < 8 && n < layered; c++) {
            if (grid[r][c] == 1) {
              grid[r][c] = 2;
              n++;
            }
          }
        }
        break;
      case IceLayout.quilt:
        final r0 = 2 + rng.nextInt(3);
        final c0 = 1 + rng.nextInt(3);
        for (int r = r0; r < r0 + 3; r++) {
          for (int c = c0; c < c0 + 3; c++) {
            set(r, c, 1);
          }
        }
        break;
      case IceLayout.corners:
        for (int r = 0; r < 2; r++) {
          for (int c = 0; c < 2; c++) {
            set(r, c, 1);
            set(7 - r, 7 - c, 1);
            set(r, 7 - c, 1);
            set(7 - r, c, 1);
          }
        }
        break;
      case IceLayout.checker:
        for (int r = 2; r < 8; r++) {
          for (int c = 0; c < 8; c++) {
            if ((r + c) % 2 == 0) set(r, c, 1);
          }
        }
        break;
      case IceLayout.core:
        for (int r = 3; r <= 4; r++) {
          for (int c = 3; c <= 4; c++) {
            set(r, c, 2);
          }
        }
        for (int r = 2; r <= 5; r++) {
          for (int c = 2; c <= 5; c++) {
            if (grid[r][c] == 0) set(r, c, 1);
          }
        }
        break;
      case IceLayout.pillars:
        for (int c = 1; c <= 6; c += 2) {
          for (int r = 2; r < 8; r++) {
            set(r, c, 1);
          }
        }
        break;
    }

    int total = 0;
    for (final row in grid) {
      for (final v in row) {
        total += v;
      }
    }
    return (grid, total);
  }
}
