import 'dart:math' as math;
import '../models/board.dart';
import '../models/gem.dart';

/// A special gem that should be created on the board after a match clears.
class SpecialSpawn {
  final Pos pos;
  final GemType type;
  final SpecialType special;

  const SpecialSpawn(this.pos, this.type, this.special);
}

/// One gem falling from [fromRow] to [toRow] inside column [col].
/// New gems are spawned above the board, so [fromRow] can be negative.
class FallMove {
  final Gem gem;
  final int fromRow;
  final int toRow;
  final int col;

  const FallMove(this.gem, this.fromRow, this.toRow, this.col);

  int get distance => toRow - fromRow;
}

/// One cascade step: a set of cleared cells, the gems that were removed,
/// newly spawned specials and the falls that happened afterwards.
class ResolveStep {
  final Set<Pos> cleared;
  final List<Gem> clearedGems;
  /// The cleared gems keyed by the cell they occupied before removal.
  final Map<Pos, Gem> clearedAt;
  final int points;
  final int cascade;
  final List<SpecialSpawn> spawns;
  final List<FallMove> falls;

  const ResolveStep({
    required this.cleared,
    required this.clearedGems,
    required this.clearedAt,
    required this.points,
    required this.cascade,
    required this.spawns,
    required this.falls,
  });

  bool get isBig => cleared.length >= 6;
}

/// Core match-3 rules: match detection, special gems, gravity and refill.
/// The engine mutates [board] in place; the game controller drives the loop
/// step by step so that it can animate between steps.
class Engine {
  final Board board;
  final math.Random rng;

  /// The gem types that may appear on this board (levels use 5-7 types).
  final List<GemType> palette;

  /// Cells that are blocked/empty on this level.
  final Set<Pos> holes;

  Engine({Board? board, math.Random? rng, List<GemType>? palette, Set<Pos>? holes})
      : board = board ?? Board(),
        rng = rng ?? math.Random(),
        palette = palette ?? GemType.values,
        holes = holes ?? const {};

  bool isHole(int r, int c) => holes.contains(Pos(r, c));

  GemType _randType() => palette[rng.nextInt(palette.length)];

  int get rows => Board.rows;
  int get cols => Board.cols;

  bool inBounds(Pos p) => p.r >= 0 && p.r < rows && p.c >= 0 && p.c < cols;

  Gem? gemAt(Pos p) => inBounds(p) ? board.at(p.r, p.c) : null;

  // ---------------------------------------------------------------- setup

  /// Generates a fresh board with no initial matches and at least one move.
  void newBoard({int specialChance = 6}) {
    for (int attempt = 0; attempt < 80; attempt++) {
      board.clearAll();
      for (int r = 0; r < rows; r++) {
        for (int c = 0; c < cols; c++) {
          if (isHole(r, c)) continue;
          final allowed = <GemType>[];
          for (final t in palette) {
            if (!_wouldMatch(r, c, t)) allowed.add(t);
          }
          final type = allowed.isEmpty
              ? _randType()
              : allowed[rng.nextInt(allowed.length)];
          final sp = _rollSpecial(specialChance);
          board.place(Gem(board.nextId++, type, special: sp), r, c);
        }
      }
      if (findValidMoves(limit: 1).isNotEmpty) return;
    }
    // Extremely unlikely fallback: no guaranteed move check.
  }

  SpecialType _rollSpecial(int chance) {
    if (rng.nextInt(100) < chance) {
      final roll = rng.nextInt(100);
      if (roll < 22) return SpecialType.bomb;
      if (roll < 60) return SpecialType.lineH;
      return SpecialType.lineV;
    }
    return SpecialType.none;
  }

  bool _wouldMatch(int r, int c, GemType t) {
    if (c >= 2) {
      final g1 = board.at(r, c - 1), g2 = board.at(r, c - 2);
      if (g1 != null && g2 != null && g1.type == t && g2.type == t) return true;
    }
    if (r >= 2) {
      final g1 = board.at(r - 1, c), g2 = board.at(r - 2, c);
      if (g1 != null && g2 != null && g1.type == t && g2.type == t) return true;
    }
    return false;
  }

  // -------------------------------------------------------------- matching

  /// True when the gem at (r, c) is part of a horizontal or vertical run of 3+.
  bool _matchAt(int r, int c) {
    final g = board.at(r, c);
    if (g == null || g.isRainbow) return false;
    int count = 1;
    for (int cc = c - 1; cc >= 0; cc--) {
      final o = board.at(r, cc);
      if (o == null || o.isRainbow || o.type != g.type) break;
      count++;
    }
    for (int cc = c + 1; cc < cols; cc++) {
      final o = board.at(r, cc);
      if (o == null || o.isRainbow || o.type != g.type) break;
      count++;
    }
    if (count >= 3) return true;
    count = 1;
    for (int rr = r - 1; rr >= 0; rr--) {
      final o = board.at(rr, c);
      if (o == null || o.isRainbow || o.type != g.type) break;
      count++;
    }
    for (int rr = r + 1; rr < rows; rr++) {
      final o = board.at(rr, c);
      if (o == null || o.isRainbow || o.type != g.type) break;
      count++;
    }
    return count >= 3;
  }

  bool _matchAtPos(Pos p) => _matchAt(p.r, p.c);

  /// Finds every horizontal and vertical run of 3+ equal colored gems.
  List<MatchGroup> findMatches() {
    final groups = <MatchGroup>[];
    for (int r = 0; r < rows; r++) {
      int c = 0;
      while (c < cols) {
        final g = board.at(r, c);
        if (g == null || g.isRainbow) {
          c++;
          continue;
        }
        int end = c + 1;
        while (end < cols) {
          final o = board.at(r, end);
          if (o == null || o.isRainbow || o.type != g.type) break;
          end++;
        }
        final len = end - c;
        if (len >= 3) {
          groups.add(MatchGroup(
            List<Pos>.generate(len, (i) => Pos(r, c + i)),
            g.type,
            true,
            len,
          ));
        }
        c = end;
      }
    }
    for (int c = 0; c < cols; c++) {
      int r = 0;
      while (r < rows) {
        final g = board.at(r, c);
        if (g == null || g.isRainbow) {
          r++;
          continue;
        }
        int end = r + 1;
        while (end < rows) {
          final o = board.at(end, c);
          if (o == null || o.isRainbow || o.type != g.type) break;
          end++;
        }
        final len = end - r;
        if (len >= 3) {
          groups.add(MatchGroup(
            List<Pos>.generate(len, (i) => Pos(r + i, c)),
            g.type,
            false,
            len,
          ));
        }
        r = end;
      }
    }
    return groups;
  }

  // ---------------------------------------------------------------- moves

  bool isValidMove(Pos a, Pos b) {
    if (!inBounds(a) || !inBounds(b) || !a.isAdjacent(b)) return false;
    final ga = gemAt(a), gb = gemAt(b);
    if (ga == null || gb == null) return false;
    if (ga.isSpecial || gb.isSpecial) return true;
    board.swap(a, b);
    final ok = _matchAt(a.r, a.c) || _matchAt(b.r, b.c);
    board.swap(a, b);
    return ok;
  }

  /// Lists playable swaps. Match producing moves come first; swaps that
  /// trigger a special gem are added when no plain match exists (or when
  /// [includeSpecials] is true). [limit] 0 means no limit.
  List<List<Pos>> findValidMoves({int limit = 0, bool includeSpecials = false}) {
    final moves = <List<Pos>>[];
    final specialMoves = <List<Pos>>[];
    const dirs = [Pos(0, 1), Pos(1, 0)];
    for (int r = 0; r < rows; r++) {
      for (int c = 0; c < cols; c++) {
        for (final d in dirs) {
          final a = Pos(r, c);
          final b = Pos(r + d.r, c + d.c);
          if (b.r >= rows || b.c >= cols) continue;
          final ga = board.at(a.r, a.c);
          final gb = board.at(b.r, b.c);
          if (ga == null || gb == null) continue;
          if (ga.isSpecial || gb.isSpecial) {
            specialMoves.add([a, b]);
            continue;
          }
          board.swap(a, b);
          final ok = _matchAt(a.r, a.c) || _matchAt(b.r, b.c);
          board.swap(a, b);
          if (ok) {
            moves.add([a, b]);
            if (limit > 0 && moves.length >= limit) return moves;
          }
        }
      }
    }
    if (includeSpecials || (moves.isEmpty)) {
      moves.addAll(specialMoves);
    }
    return moves;
  }

  bool hasValidMove() => findValidMoves(limit: 1).isNotEmpty;

  /// Returns the best hint available: a match producing move if there is one,
  /// otherwise a special triggering move, otherwise null.
  List<Pos>? findHint() {
    final m = findValidMoves(limit: 1);
    return m.isEmpty ? null : m.first;
  }

  // -------------------------------------------------------------- clearing

  void _addRow(Set<Pos> clear, List<Pos> queue, int r) {
    for (int c = 0; c < cols; c++) {
      if (board.at(r, c) == null) continue;
      final p = Pos(r, c);
      clear.add(p);
      queue.add(p);
    }
  }

  void _addCol(Set<Pos> clear, List<Pos> queue, int c) {
    for (int r = 0; r < rows; r++) {
      if (board.at(r, c) == null) continue;
      final p = Pos(r, c);
      clear.add(p);
      queue.add(p);
    }
  }

  void _addSquare(Set<Pos> clear, List<Pos> queue, Pos center, int size) {
    final half = size ~/ 2;
    for (int r = center.r - half; r <= center.r + half; r++) {
      for (int c = center.c - half; c <= center.c + half; c++) {
        if (r < 0 || r >= rows || c < 0 || c >= cols) continue;
        if (board.at(r, c) == null) continue;
        final p = Pos(r, c);
        clear.add(p);
        queue.add(p);
      }
    }
  }

  /// Adds three full rows and three full columns centered on [center].
  void _addThreeRowsCols(Set<Pos> clear, List<Pos> queue, Pos center) {
    for (int dr = -1; dr <= 1; dr++) {
      final r = center.r + dr;
      if (r >= 0 && r < rows) _addRow(clear, queue, r);
    }
    for (int dc = -1; dc <= 1; dc++) {
      final c = center.c + dc;
      if (c >= 0 && c < cols) _addCol(clear, queue, c);
    }
  }

  void _addAllOfType(Set<Pos> clear, List<Pos> queue, GemType type) {
    for (int r = 0; r < rows; r++) {
      for (int c = 0; c < cols; c++) {
        final o = board.at(r, c);
        if (o != null && o.type == type && !o.isRainbow) {
          final p = Pos(r, c);
          clear.add(p);
          queue.add(p);
        }
      }
    }
  }

  /// Computes every cell that is cleared on this cascade step, taking
  /// special gems, chain reactions and swap combos into account.
  Set<Pos> computeClearSet(List<MatchGroup> groups, {Pos? swapA, Pos? swapB}) {
    final clear = <Pos>{};
    for (final g in groups) {
      clear.addAll(g.cells);
    }

    final queue = <Pos>[];

    if (swapA != null && swapB != null) {
      final ga = gemAt(swapA);
      final gb = gemAt(swapB);
      if (ga != null && gb != null) {
        final sa = ga.special;
        final sb = gb.special;
        final rainbowA = sa == SpecialType.rainbow;
        final rainbowB = sb == SpecialType.rainbow;

        if (rainbowA && rainbowB) {
          // Two rainbow gems: wipe the whole board.
          for (int r = 0; r < rows; r++) {
            for (int c = 0; c < cols; c++) {
              if (board.at(r, c) != null) clear.add(Pos(r, c));
            }
          }
          return clear;
        }

        if (rainbowA || rainbowB) {
          final rainbowPos = rainbowA ? swapA : swapB;
          final otherPos = rainbowA ? swapB : swapA;
          final other = gemAt(otherPos)!;
          clear.add(rainbowPos);
          clear.add(otherPos);
          _addAllOfType(clear, queue, other.type);
          if (other.special != SpecialType.none) queue.add(otherPos);
        } else if (sa != SpecialType.none && sb != SpecialType.none) {
          // line / bomb combinations
          final aBomb = sa == SpecialType.bomb;
          final bBomb = sb == SpecialType.bomb;
          if (aBomb && bBomb) {
            _addSquare(clear, queue, swapA, 5);
          } else if (aBomb || bBomb) {
            _addThreeRowsCols(clear, queue, aBomb ? swapA : swapB);
          } else {
            _addRow(clear, queue, swapA.r);
            _addCol(clear, queue, swapA.c);
          }
          clear.add(swapA);
          clear.add(swapB);
        }

        // Any special gem sitting on the swap positions always fires.
        if (sa != SpecialType.none && !rainbowA) queue.add(swapA);
        if (sb != SpecialType.none && !rainbowB) queue.add(swapB);
      }
    }

    final processed = <Pos>{};
    while (queue.isNotEmpty) {
      final p = queue.removeLast();
      if (!processed.add(p)) continue;
      final g = gemAt(p);
      if (g == null) continue;
      switch (g.special) {
        case SpecialType.none:
          break;
        case SpecialType.lineH:
          _addRow(clear, queue, p.r);
          break;
        case SpecialType.lineV:
          _addCol(clear, queue, p.c);
          break;
        case SpecialType.bomb:
          _addSquare(clear, queue, p, 3);
          break;
        case SpecialType.rainbow:
          // A rainbow gem destroyed by a blast wipes its own color.
          _addAllOfType(clear, queue, g.type);
          break;
      }
    }
    return clear;
  }

  /// Decides which special gems are created by the given match groups.
  List<SpecialSpawn> planSpawns(List<MatchGroup> groups, {Set<Pos> preferred = const {}}) {
    final spawns = <SpecialSpawn>[];
    final used = <Pos>{};
    final ordered = [...groups]..sort((a, b) => b.length.compareTo(a.length));

    // 1) Five in a row -> rainbow gem
    for (final g in ordered.where((g) => g.length >= 5)) {
      final p = _pickSpawnPos(g, preferred, used);
      if (p == null) continue;
      used.add(p);
      spawns.add(SpecialSpawn(p, g.type, SpecialType.rainbow));
    }

    // 2) L / T shapes -> bomb
    for (final h in groups.where((g) => g.horizontal)) {
      for (final v in groups.where((g) => !g.horizontal)) {
        if (h.type != v.type) continue;
        for (final p in h.cells) {
          if (v.cells.contains(p) && !used.contains(p)) {
            used.add(p);
            spawns.add(SpecialSpawn(p, h.type, SpecialType.bomb));
          }
        }
      }
    }

    // 3) Four in a row -> line gem
    for (final g in ordered.where((g) => g.length == 4)) {
      final p = _pickSpawnPos(g, preferred, used);
      if (p == null) continue;
      used.add(p);
      spawns.add(SpecialSpawn(
        p,
        g.type,
        g.horizontal ? SpecialType.lineH : SpecialType.lineV,
      ));
    }
    return spawns;
  }

  Pos? _pickSpawnPos(MatchGroup g, Set<Pos> preferred, Set<Pos> used) {
    for (final p in g.cells) {
      if (preferred.contains(p) && !used.contains(p)) return p;
    }
    final mid = g.cells[g.cells.length ~/ 2];
    if (!used.contains(mid)) return mid;
    for (final p in g.cells) {
      if (!used.contains(p)) return p;
    }
    return null;
  }

  /// Removes every gem in [cells] from the board and returns the removed gems.
  List<Gem> clearCells(Iterable<Pos> cells) {
    final removed = <Gem>[];
    for (final p in cells) {
      if (!inBounds(p)) continue;
      final g = board.at(p.r, p.c);
      if (g != null) {
        removed.add(g);
        board.cells[p.r][p.c] = null;
      }
    }
    return removed;
  }

  /// Places freshly created special gems on the board (before gravity).
  void applySpawns(List<SpecialSpawn> spawns) {
    for (final s in spawns) {
      if (!inBounds(s.pos)) continue;
      final g = Gem(board.nextId++, s.type, special: s.special);
      board.place(g, s.pos.r, s.pos.c);
    }
  }

  /// Applies gravity, spawns new gems from the top and reports every fall.
  List<FallMove> applyGravityAndRefill({int specialChance = 6}) {
    final falls = <FallMove>[];
    for (int c = 0; c < cols; c++) {
      int bottom = rows - 1;
      while (bottom >= 0) {
        if (isHole(bottom, c)) {
          bottom--;
          continue;
        }
        // find the contiguous non-hole segment [top, bottom]
        int top = bottom;
        while (top - 1 >= 0 && !isHole(top - 1, c)) {
          top--;
        }
        int write = bottom;
        for (int r = bottom; r >= top; r--) {
          final g = board.at(r, c);
          if (g == null) continue;
          if (r != write) {
            board.cells[write][c] = g;
            board.cells[r][c] = null;
            falls.add(FallMove(g, r, write, c));
          }
          write--;
        }
        final missing = write - top + 1;
        for (int r = write; r >= top; r--) {
          final g = Gem(board.nextId++, _randType(), special: _rollSpecial(specialChance));
          board.place(g, r, c);
          falls.add(FallMove(g, r - missing, r, c));
        }
        bottom = top - 1;
      }
    }
    return falls;
  }

  int scoreStep(Set<Pos> cleared, int cascade, List<SpecialSpawn> spawns) {
    double pts = cleared.length * 10.0;
    if (cascade > 1) pts *= 1 + (cascade - 1) * 0.5;
    for (final s in spawns) {
      switch (s.special) {
        case SpecialType.rainbow:
          pts += 500;
          break;
        case SpecialType.bomb:
          pts += 300;
          break;
        case SpecialType.lineH:
        case SpecialType.lineV:
          pts += 150;
          break;
        default:
          break;
      }
    }
    return pts.round();
  }

  /// Performs one cascade step synchronously. Returns null when there is
  /// nothing left to clear.
  ResolveStep? step({Pos? swapA, Pos? swapB, required int cascade, bool isFirst = false}) {
    final groups = findMatches();
    final clear = computeClearSet(
      groups,
      swapA: isFirst ? swapA : null,
      swapB: isFirst ? swapB : null,
    );
    if (clear.isEmpty) return null;
    final preferred = <Pos>{
      if (isFirst && swapA != null) swapA,
      if (isFirst && swapB != null) swapB,
    };
    final spawns = planSpawns(groups, preferred: preferred);
    final clearedGems = <Gem>[];
    final clearedAt = <Pos, Gem>{};
    for (final p in clear) {
      final g = board.at(p.r, p.c);
      if (g != null) {
        clearedGems.add(g);
        clearedAt[p] = g;
      }
    }
    clearCells(clear);
    applySpawns(spawns);
    final falls = applyGravityAndRefill();
    return ResolveStep(
      cleared: clear,
      clearedGems: clearedGems,
      clearedAt: clearedAt,
      points: scoreStep(clear, cascade, spawns),
      cascade: cascade,
      spawns: spawns,
      falls: falls,
    );
  }

  // -------------------------------------------------------------- shuffle

  /// Shuffles the gems in place until the board has no immediate match and
  /// at least one valid move.
  void shuffleBoard() {
    final gems = <Gem>[];
    final cells = <Pos>[];
    for (int r = 0; r < rows; r++) {
      for (int c = 0; c < cols; c++) {
        if (isHole(r, c)) continue;
        cells.add(Pos(r, c));
        final g = board.at(r, c);
        if (g != null) {
          g.resetAnim();
          gems.add(g);
        }
      }
    }
    if (gems.length != cells.length) return;
    for (int attempt = 0; attempt < 300; attempt++) {
      gems.shuffle(rng);
      for (int i = 0; i < cells.length; i++) {
        board.cells[cells[i].r][cells[i].c] = gems[i];
      }
      if (findMatches().isEmpty && findValidMoves(limit: 1).isNotEmpty) return;
    }
  }
}
