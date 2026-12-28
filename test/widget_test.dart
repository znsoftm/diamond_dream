import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';

import 'package:diamond_dream/game/engine.dart';
import 'package:diamond_dream/game/levels.dart';
import 'package:diamond_dream/models/board.dart';
import 'package:diamond_dream/models/gem.dart';
import 'package:diamond_dream/ui/widgets/gem_painter.dart';

Set<Pos> _holesOf(LevelDef l) {
  final s = <Pos>{};
  for (int r = 0; r < 8; r++) {
    for (int c = 0; c < 8; c++) {
      if (l.hole[r][c]) s.add(Pos(r, c));
    }
  }
  return s;
}

Engine _engineFor(LevelDef l, int seed) {
  final e = Engine(
    rng: math.Random(seed),
    palette: l.palette,
    holes: _holesOf(l),
  );
  e.newBoard();
  return e;
}

/// Fills the board with a match-free pattern; 5+ palette types required.
void _fillRest(Board b, List<GemType> palette) {
  int id = 10000;
  for (int r = 0; r < Board.rows; r++) {
    for (int c = 0; c < Board.cols; c++) {
      final t = palette[(c + r * 2) % palette.length];
      b.place(Gem(id++, t), r, c);
    }
  }
}

void main() {
  group('level catalog', () {
    test('contains 100 well formed levels', () {
      expect(LevelCatalog.all.length, 100);
      expect(LevelCatalog.chapterNames.length, 10);
      for (int i = 0; i < 100; i++) {
        final l = LevelCatalog.all[i];
        expect(l.id, i + 1);
        expect(l.name.trim().isNotEmpty, isTrue, reason: 'level ${l.id} name');
        expect(l.palette.length, inInclusiveRange(5, 7));
        expect(l.palette.toSet().length, l.palette.length);
        expect(l.moves, inInclusiveRange(8, 40));
        expect(l.scoreGoal, greaterThan(0));
        expect(l.star2, greaterThan(l.scoreGoal));
        expect(l.star3, greaterThan(l.star2));
        expect(l.ice.length, 8);
        expect(l.hole.length, 8);
        int open = 0;
        for (int r = 0; r < 8; r++) {
          expect(l.ice[r].length, 8);
          expect(l.hole[r].length, 8);
          for (int c = 0; c < 8; c++) {
            expect(l.hole[r][c] && l.ice[r][c] > 0, isFalse,
                reason: 'ice under hole L${l.id} ($r,$c)');
            if (!l.hole[r][c]) open++;
          }
        }
        expect(open, greaterThanOrEqualTo(40), reason: 'too many holes L${l.id}');
        for (final k in l.collect.keys) {
          expect(l.palette.contains(k), isTrue);
        }
      }
      expect(LevelCatalog.byId(1).id, 1);
      expect(LevelCatalog.byId(100).id, 100);
    });
  });

  group('engine board setup', () {
    test('every level starts with a playable board', () {
      for (final l in LevelCatalog.all) {
        for (int seed = 0; seed < 3; seed++) {
          final e = _engineFor(l, l.id * 10 + seed);
          for (int r = 0; r < 8; r++) {
            for (int c = 0; c < 8; c++) {
              final g = e.board.at(r, c);
              if (e.isHole(r, c)) {
                expect(g, isNull, reason: 'hole filled L${l.id}');
              } else {
                expect(g, isNotNull, reason: 'empty cell L${l.id} ($r,$c)');
                expect(l.palette.contains(g!.type), isTrue);
              }
            }
          }
          expect(e.findMatches(), isEmpty,
              reason: 'initial match L${l.id} seed $seed');
          expect(e.hasValidMove(), isTrue,
              reason: 'no valid move L${l.id} seed $seed');
        }
      }
    });
  });

  group('move legality', () {
    test('hint and valid move list agree; invalid swaps rejected', () {
      final l = LevelCatalog.byId(30);
      final e = _engineFor(l, 5);
      final moves = e.findValidMoves();
      expect(moves, isNotEmpty);
      for (final m in moves) {
        expect(m[0].isAdjacent(m[1]), isTrue);
        expect(e.isValidMove(m[0], m[1]), isTrue);
      }
      expect(e.findHint(), isNotNull);
      expect(e.isValidMove(const Pos(0, 0), const Pos(0, 0)), isFalse);
      expect(e.isValidMove(const Pos(0, 0), const Pos(3, 3)), isFalse);
      expect(e.isValidMove(const Pos(0, 0), const Pos(-1, 0)), isFalse);
    });
  });

  group('resolving moves', () {
    test('1000 random valid moves keep the board healthy on 10 levels', () {
      int totalCleared = 0, totalSpecials = 0;
      for (final id in [1, 7, 15, 24, 35, 46, 58, 67, 79, 95]) {
        final l = LevelCatalog.byId(id);
        final e = _engineFor(l, 900 + id);
        int score = 0;
        for (int move = 0; move < 100; move++) {
          final moves = e.findValidMoves();
          expect(moves, isNotEmpty, reason: 'stuck L$id move $move');
          final m = moves[move % moves.length];
          final ga0 = e.board.at(m[0].r, m[0].c)!;
          final gb0 = e.board.at(m[1].r, m[1].c)!;
          if (!ga0.isSpecial && !gb0.isSpecial) {
            expect(ga0.type == gb0.type, isFalse,
                reason: 'valid move of same type');
          }
          e.board.swap(m[0], m[1]);
          final step =
              e.step(swapA: m[0], swapB: m[1], cascade: 1, isFirst: true);
          expect(step, isNotNull, reason: 'valid move cleared nothing');
          expect(step!.cleared, isNotEmpty);
          expect(step.points, greaterThan(0));
          score += step.points;
          totalCleared += step.cleared.length;
          totalSpecials += step.spawns.length;
          int cascade = 2;
          while (true) {
            final s = e.step(cascade: cascade);
            if (s == null) break;
            score += s.points;
            totalCleared += s.cleared.length;
            totalSpecials += s.spawns.length;
            cascade++;
            expect(cascade, lessThan(30), reason: 'runaway cascade');
          }
          // board integrity after the cascade settles
          for (int r = 0; r < 8; r++) {
            for (int c = 0; c < 8; c++) {
              final g = e.board.at(r, c);
              if (e.isHole(r, c)) {
                expect(g, isNull, reason: 'hole got filled L$id');
              } else {
                expect(g, isNotNull, reason: 'cell empty after settle L$id');
                expect(l.palette.contains(g!.type), isTrue);
              }
            }
          }
          expect(e.findMatches(), isEmpty, reason: 'residual match L$id');
          if (!e.hasValidMove()) {
            e.shuffleBoard();
            expect(e.hasValidMove(), isTrue, reason: 'shuffle left stuck L$id');
            expect(e.findMatches(), isEmpty, reason: 'shuffle left match L$id');
          }
        }
        expect(score, greaterThan(0));
      }
      expect(totalCleared, greaterThan(3000));
      expect(totalSpecials, greaterThan(50));
    });
  });

  group('special gems', () {
    test('four in a row spawns a line gem', () {
      final palette = GemType.values.sublist(0, 5);
      final e = Engine(rng: math.Random(3), palette: palette);
      _fillRest(e.board, palette);
      for (int c = 1; c <= 4; c++) {
        e.board.place(Gem(900 + c, palette[0]), 3, c);
      }
      final groups = e.findMatches();
      expect(groups.any((g) => g.length == 4 && g.horizontal), isTrue);
      final step = e.step(cascade: 1);
      expect(step, isNotNull);
      expect(step!.spawns.length, 1);
      expect(step.spawns.first.special,
          anyOf(SpecialType.lineH, SpecialType.lineV));
      final spawned = e.board.at(step.spawns.first.pos.r, step.spawns.first.pos.c);
      expect(spawned, isNotNull);
      expect(spawned!.isSpecial, isTrue);
    });

    test('five in a row spawns a rainbow gem', () {
      final palette = GemType.values.sublist(0, 5);
      final e = Engine(rng: math.Random(3), palette: palette);
      _fillRest(e.board, palette);
      for (int c = 0; c <= 4; c++) {
        e.board.place(Gem(800 + c, palette[0]), 4, c);
      }
      final step = e.step(cascade: 1);
      expect(step, isNotNull);
      expect(step!.spawns.any((s) => s.special == SpecialType.rainbow), isTrue);
    });

    test('swapping a rainbow with a gem clears its colour', () {
      final palette = GemType.values.sublist(0, 5);
      final e = Engine(rng: math.Random(3), palette: palette);
      _fillRest(e.board, palette);
      final rainbow = Gem(700, palette[1], special: SpecialType.rainbow);
      e.board.place(rainbow, 3, 3);
      // swap with (3,4) which has palette[(4 + 6) % 5] = palette[0]
      final partnerType = e.board.at(3, 4)!.type;
      int onBoard = 0;
      for (int r = 0; r < 8; r++) {
        for (int c = 0; c < 8; c++) {
          if (e.board.at(r, c)?.type == partnerType) onBoard++;
        }
      }
      expect(e.isValidMove(const Pos(3, 3), const Pos(3, 4)), isTrue);
      e.board.swap(const Pos(3, 3), const Pos(3, 4));
      final step = e.step(
          swapA: const Pos(3, 3), swapB: const Pos(3, 4), cascade: 1, isFirst: true);
      expect(step, isNotNull);
      expect(step!.cleared.length, greaterThanOrEqualTo(onBoard));
    });
  });

  group('gem painter', () {
    test('paints every gem and special without throwing', () {
      for (final t in GemType.values) {
        for (final sp in SpecialType.values) {
          final rec = ui.PictureRecorder();
          final canvas = ui.Canvas(rec);
          GemPainter(type: t, special: sp, glow: 0.5).paint(canvas, const ui.Size(96, 96));
          final pic = rec.endRecording();
          expect(pic.approximateBytesUsed, greaterThan(0));
        }
      }
    });
  });
}
