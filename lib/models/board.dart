import 'dart:math' as math;
import 'gem.dart';

class MatchGroup {
  final List<Pos> cells;
  final GemType type;
  final bool horizontal;
  final int length;

  const MatchGroup(this.cells, this.type, this.horizontal, this.length);
}

class MoveResult {
  final int matched;
  final int createdSpecial;
  final int lineCleared;
  final int cascade;
  final int points;

  const MoveResult({
    this.matched = 0,
    this.createdSpecial = 0,
    this.lineCleared = 0,
    this.cascade = 1,
    this.points = 0,
  });
}

class Board {
  static const int rows = 8;
  static const int cols = 8;

  final List<List<Gem?>> cells = List.generate(rows, (_) => List<Gem?>.filled(cols, null));
  int nextId = 1;

  void clearAll() {
    for (final row in cells) {
      row.fillRange(0, cols, null);
    }
  }

  Gem? at(int r, int c) => cells[r][c];

  void place(Gem g, int r, int c) {
    cells[r][c] = g;
  }

  void swap(Pos a, Pos b) {
    final t = cells[a.r][a.c];
    cells[a.r][a.c] = cells[b.r][b.c];
    cells[b.r][b.c] = t;
  }

  Gem createGem(int r, int c, {GemType? type, SpecialType special = SpecialType.none, bool randomSpecial = false}) {
    final t = type ?? GemType.values[_rng.nextInt(GemType.values.length)];
    SpecialType sp = special;
    if (randomSpecial && sp == SpecialType.none) {
      final roll = _rng.nextDouble();
      if (roll < 0.02) {
        sp = SpecialType.bomb;
      } else if (roll < 0.07) {
        sp = SpecialType.lineH;
      } else if (roll < 0.12) {
        sp = SpecialType.lineV;
      }
    }
    final g = Gem(nextId++, t, special: sp);
    cells[r][c] = g;
    return g;
  }

  static final math.Random _rng = math.Random();
  static math.Random get rng => _rng;
}
