import 'dart:math' as math;

enum GemType { ruby, sapphire, emerald, topaz, amethyst, aquamarine, citrine }

enum SpecialType { none, lineH, lineV, bomb, rainbow }

class Pos {
  final int r;
  final int c;
  const Pos(this.r, this.c);

  @override
  bool operator ==(Object other) => other is Pos && other.r == r && other.c == c;

  @override
  int get hashCode => r * 1000 + c;

  Pos operator +(Pos o) => Pos(r + o.r, c + o.c);

  bool isAdjacent(Pos o) => (r - o.r).abs() + (c - o.c).abs() == 1;

  @override
  String toString() => '($r,$c)';
}

/// A single gem on the board. Offsets are expressed in cell units and are
/// animated by the game controller.
class Gem {
  final int id;
  final GemType type;
  SpecialType special;
  double dx = 0;
  double dy = 0;
  double scale = 1;
  double alpha = 1;
  double rot = 0;
  double flash = 0;
  bool clearing = false;

  Gem(this.id, this.type, {this.special = SpecialType.none});

  bool get isSpecial => special != SpecialType.none;
  bool get isRainbow => special == SpecialType.rainbow;

  void resetAnim() {
    dx = 0;
    dy = 0;
    scale = 1;
    alpha = 1;
    rot = 0;
    flash = 0;
    clearing = false;
  }

  double dist(Pos p) => math.sqrt(dx * dx + dy * dy);
}


extension GemTypeZh on GemType {
  String get zhName => switch (this) {
        GemType.ruby => '红宝石',
        GemType.sapphire => '蓝宝石',
        GemType.emerald => '祖母绿',
        GemType.topaz => '黄玉',
        GemType.amethyst => '紫水晶',
        GemType.aquamarine => '海蓝宝',
        GemType.citrine => '琥珀晶',
      };

  String get label => switch (this) {
        GemType.ruby => '红',
        GemType.sapphire => '蓝',
        GemType.emerald => '绿',
        GemType.topaz => '黄',
        GemType.amethyst => '紫',
        GemType.aquamarine => '青',
        GemType.citrine => '橙',
      };
}

extension SpecialTypeZh on SpecialType {
  String get zhName => switch (this) {
        SpecialType.none => '普通宝石',
        SpecialType.lineH => '横向冲击',
        SpecialType.lineV => '纵向冲击',
        SpecialType.bomb => '十字爆破',
        SpecialType.rainbow => '钻石彩星',
      };
}
