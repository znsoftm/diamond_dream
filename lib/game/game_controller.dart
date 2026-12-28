import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';

import '../models/board.dart';
import '../models/gem.dart';
import '../services/audio_service.dart';
import 'engine.dart';
import 'levels.dart';

enum GameStatus { playing, won, lost }

class _Anim {
  final Gem gem;
  final double at;
  final double dur;
  final double dx0, dy0, dx1, dy1;
  final double s0, s1, a0, a1;
  final int curve; // 0 linear, 1 easeOut, 2 easeIn, 3 backOut, 4 elastic

  _Anim(
    this.gem, {
    required this.at,
    required this.dur,
    this.dx0 = 0,
    this.dy0 = 0,
    this.dx1 = 0,
    this.dy1 = 0,
    this.s0 = 1,
    this.s1 = 1,
    this.a0 = 1,
    this.a1 = 1,
    this.curve = 1,
  });
}

double _ease(int curve, double t) {
  switch (curve) {
    case 2:
      return t * t;
    case 3:
      final c = 1.70158;
      final u = t - 1;
      return 1 + (c + 1) * u * u * u + c * u * u;
    case 4:
      if (t == 0 || t == 1) return t;
      return math.pow(2, -9 * t) * math.sin((t * 10 - 0.75) * (2 * math.pi) / 3) + 1;
    default:
      return 1 - math.pow(1 - t, 2.2).toDouble();
  }
}

/// Drives a single level: input, animation timeline, score, goals, state.
class GameController extends ChangeNotifier {
  GameController({required TickerProvider vsync, required this.level})
      : engine = Engine(palette: level.palette, holes: _holesOf(level)) {
    _ticker = vsync.createTicker(_onTick);
    _ice = [for (final row in level.ice) List<int>.from(row)];
    iceLeft = 0;
    for (final row in _ice) {
      for (final v in row) {
        iceLeft += v;
      }
    }
    collected = {for (final k in level.collect.keys) k: 0};
    _startBoard();
  }

  final LevelDef level;
  final Engine engine;
  late final Ticker _ticker;
  late final List<List<int>> _ice;

  Board get board => engine.board;

  /// Remaining ice layers per cell (0 = no ice).
  List<List<int>> get iceGrid => _ice;
  int score = 0;
  int movesLeft = 0;
  int iceLeft = 0;
  late Map<GemType, int> collected;
  int bestCombo = 1;
  int cascadeNow = 0;
  GameStatus status = GameStatus.playing;
  Pos? selected;
  Pos? hintA;
  Pos? hintB;
  double idleSeconds = 0;
  bool busy = false;
  int lastGain = 0;
  Pos? gainPos;
  double gainTimer = 0;
  int shuffles = 0;

  final List<_Anim> _anims = [];
  Completer<void>? _done;
  double _animTotal = 0;
  double _animTime = 0;
  bool _tickRunning = false;

  static Set<Pos> _holesOf(LevelDef l) {
    final out = <Pos>{};
    for (int r = 0; r < l.hole.length; r++) {
      for (int c = 0; c < l.hole[r].length; c++) {
        if (l.hole[r][c]) out.add(Pos(r, c));
      }
    }
    return out;
  }

  void _startBoard() {
    engine.newBoard();
    movesLeft = level.moves;
    score = 0;
    status = GameStatus.playing;
    busy = false;
    selected = null;
    cascadeNow = 0;
    bestCombo = 1;
    idleSeconds = 0;
  }

  void restart() {
    _ice.clear();
    for (final row in level.ice) {
      _ice.add(List<int>.from(row));
    }
    iceLeft = 0;
    for (final row in _ice) {
      for (final v in row) {
        iceLeft += v;
      }
    }
    collected = {for (final k in level.collect.keys) k: 0};
    _anims.clear();
    _ticker.stop();
    _tickRunning = false;
    _startBoard();
    AudioService.instance.play('click');
    notifyListeners();
  }

  int iceAt(int r, int c) => _ice[r][c];
  bool isHole(int r, int c) => engine.isHole(r, c);

  int get stars {
    if (status != GameStatus.won) return 0;
    return level.starsFor(score, won: true);
  }

  bool get scoreGoalDone => score >= level.scoreGoal;
  bool get collectDone => level.collect.entries.every((e) => (collected[e.key] ?? 0) >= e.value);
  bool get iceDone => iceLeft <= 0;

  // ------------------------------------------------------------ framing

  void _onTick(Duration elapsed) {
    final t = elapsed.inMicroseconds / 1e6;
    _animTime = t;
    for (final a in _anims) {
      final local = ((t - a.at) / a.dur).clamp(0.0, 1.0).toDouble();
      final e = _ease(a.curve, local);
      final g = a.gem;
      g.dx = a.dx0 + (a.dx1 - a.dx0) * e;
      g.dy = a.dy0 + (a.dy1 - a.dy0) * e;
      g.scale = a.s0 + (a.s1 - a.s0) * e;
      g.alpha = a.a0 + (a.a1 - a.a0) * e;
    }
    if (gainTimer > 0) {
      gainTimer -= 1 / 60;
    }
    if (t >= _animTotal) {
      _ticker.stop();
      _tickRunning = false;
      _anims.clear();
      final d = _done;
      _done = null;
      if (d != null && !d.isCompleted) d.complete();
    }
    notifyListeners();
  }

  Future<void> _animate(List<_Anim> anims) async {
    if (anims.isEmpty) return;
    _anims
      ..clear()
      ..addAll(anims);
    double total = 0;
    for (final a in anims) {
      total = math.max(total, a.at + a.dur);
    }
    _animTotal = total + 0.02;
    final c = Completer<void>();
    _done = c;
    if (_tickRunning) {
      _ticker.stop();
    }
    _tickRunning = true;
    _ticker.start();
    await c.future;
  }

  // ------------------------------------------------------------ input

  void tapCell(Pos p) {
    if (busy || status != GameStatus.playing) return;
    if (engine.isHole(p.r, p.c)) return;
    idleSeconds = 0;
    hintA = null;
    hintB = null;
    final g = board.at(p.r, p.c);
    if (g == null) return;
    final sel = selected;
    if (sel == null) {
      selected = p;
      AudioService.instance.play('click', volume: 0.5);
      notifyListeners();
      return;
    }
    if (sel == p) {
      selected = null;
      notifyListeners();
      return;
    }
    if (sel.isAdjacent(p)) {
      selected = null;
      _trySwap(sel, p);
    } else {
      selected = p;
      AudioService.instance.play('click', volume: 0.5);
      notifyListeners();
    }
  }

  Future<void> _trySwap(Pos a, Pos b) async {
    busy = true;
    cascadeNow = 0;
    notifyListeners();
    final ga = board.at(a.r, a.c);
    final gb = board.at(b.r, b.c);
    if (ga == null || gb == null) {
      busy = false;
      notifyListeners();
      return;
    }
    // animate swapping positions
    board.swap(a, b);
    AudioService.instance.play('swap', volume: 0.6);
    await _animate([
      _Anim(ga, at: 0, dur: 0.15, dx0: (b.c - a.c).toDouble(), dy0: (b.r - a.r).toDouble()),
      _Anim(gb, at: 0, dur: 0.15, dx0: (a.c - b.c).toDouble(), dy0: (a.r - b.r).toDouble()),
    ]);
    ga.dx = ga.dy = 0;
    gb.dx = gb.dy = 0;

    final groups = engine.findMatches();
    final specialSwap = ga.isSpecial || gb.isSpecial;
    if (groups.isEmpty && !specialSwap) {
      // invalid: animate back
      board.swap(a, b);
      AudioService.instance.play('click', volume: 0.35);
      await _animate([
        _Anim(ga, at: 0, dur: 0.15, dx0: (a.c - b.c).toDouble(), dy0: (a.r - b.r).toDouble()),
        _Anim(gb, at: 0, dur: 0.15, dx0: (b.c - a.c).toDouble(), dy0: (b.r - a.r).toDouble()),
      ]);
      ga.dx = ga.dy = 0;
      gb.dx = gb.dy = 0;
      busy = false;
      notifyListeners();
      return;
    }

    movesLeft--;
    await _resolve(a, b);
    await _settle();
  }

  // --------------------------------------------------------- resolution

  Future<void> _resolve(Pos? swapA, Pos? swapB) async {
    int cascade = 0;
    Pos? sa = swapA;
    Pos? sb = swapB;
    while (true) {
      cascade++;
      cascadeNow = cascade;
      final step = engine.step(
        swapA: sa,
        swapB: sb,
        cascade: cascade,
        isFirst: cascade == 1,
      );
      if (step == null) break;
      sa = null;
      sb = null;
      if (cascade > bestCombo) bestCombo = cascade;

      // goals: collect + ice
      for (final p in step.cleared) {
        final g = step.clearedAt[p];
        if (g != null && collected.containsKey(g.type)) {
          collected[g.type] = (collected[g.type] ?? 0) + 1;
        }
        if (p.r >= 0 && p.r < _ice.length && p.c >= 0 && p.c < _ice[p.r].length) {
          if (_ice[p.r][p.c] > 0) {
            _ice[p.r][p.c]--;
            iceLeft--;
          }
        }
      }

      score += step.points;
      lastGain = step.points;
      gainTimer = 0.9;
      if (step.cleared.isNotEmpty) {
        gainPos = step.cleared.first;
      }

      if (cascade == 1) {
        final n = 1 + (step.cleared.length ~/ 4).clamp(0, 2);
        AudioService.instance.play('match$n', volume: 0.7);
      } else {
        AudioService.instance.play('special', volume: 0.65);
      }
      if (step.spawns.isNotEmpty) {
        AudioService.instance.play('special', volume: 0.6);
      }
      notifyListeners();

      await _animateClear(step);
      await _animateFalls(step);
      if (cascade > 1) {
        // brief pause so combos read clearly
        await Future<void>.delayed(const Duration(milliseconds: 90));
      }
    }
  }

  Future<void> _animateClear(ResolveStep step) async {
    final anims = <_Anim>[];
    for (final p in step.cleared) {
      final g = step.clearedAt[p];
      if (g == null) continue;
      final delay = ((p.r + p.c) * 0.012).clamp(0.0, 0.16).toDouble();
      g.clearing = true;
      anims.add(_Anim(
        g,
        at: delay,
        dur: 0.18,
        dx0: g.dx,
        dy0: g.dy,
        dx1: g.dx,
        dy1: g.dy,
        s0: 1.18,
        s1: 0.05,
        a0: 1,
        a1: 0,
        curve: 2,
      ));
    }
    await _animate(anims);
  }

  Future<void> _animateFalls(ResolveStep step) async {
    final anims = <_Anim>[];
    for (final f in step.falls) {
      final g = f.gem;
      g.scale = 1;
      g.alpha = 1;
      g.clearing = false;
      final d = f.distance.abs();
      final fall = (f.toRow - f.fromRow).toDouble();
      // per-column offset for a natural, slightly staggered drop
      final delay = (f.col * 0.006).clamp(0.0, 0.05).toDouble();
      anims.add(_Anim(
        g,
        at: delay,
        dur: 0.2 + math.sqrt(d) * 0.055,
        dy0: -fall,
        dy1: 0,
        curve: 2,
      ));
    }
    // pop newly created specials
    return _animate(anims);
  }

  void _popSpawns(List<SpecialSpawn> spawns) {
    // Specials are popped via scale after landing; handled in _settle pulse.
  }

  Future<void> _settle() async {
    // tiny bounce for all gems that just landed
    final anims = <_Anim>[];
    for (int r = 0; r < Board.rows; r++) {
      for (int c = 0; c < Board.cols; c++) {
        final g = board.at(r, c);
        if (g == null) continue;
        g.dx = g.dx.isFinite ? 0 : 0;
        if (g.isSpecial) {
          anims.add(_Anim(g, at: 0.0, dur: 0.35, s0: 0.6, s1: 1.0, curve: 3));
        }
      }
    }
    await _animate(anims);
    for (int r = 0; r < Board.rows; r++) {
      for (int c = 0; c < Board.cols; c++) {
        board.at(r, c)?.resetAnim();
      }
    }
    cascadeNow = 0;

    // ensure there is always a move
    if (!engine.hasValidMove()) {
      shuffles++;
      engine.shuffleBoard();
      AudioService.instance.play('special', volume: 0.5);
      final anims2 = <_Anim>[];
      for (int r = 0; r < Board.rows; r++) {
        for (int c = 0; c < Board.cols; c++) {
          final g = board.at(r, c);
          if (g != null) anims2.add(_Anim(g, at: 0.0, dur: 0.4, s0: 0.2, s1: 1.0, curve: 3));
        }
      }
      await _animate(anims2);
      for (int r = 0; r < Board.rows; r++) {
        for (int c = 0; c < Board.cols; c++) {
          board.at(r, c)?.resetAnim();
        }
      }
    }

    idleSeconds = 0;
    hintA = null;
    hintB = null;
    if (_goalsDone()) {
      status = GameStatus.won;
      busy = false;
      AudioService.instance.play('win');
      notifyListeners();
      return;
    }
    if (movesLeft <= 0) {
      status = GameStatus.lost;
      busy = false;
      AudioService.instance.play('lose');
      notifyListeners();
      return;
    }
    busy = false;
    notifyListeners();
  }

  bool _goalsDone() =>
      score >= level.scoreGoal && collectDone && iceDone;

  /// Player pressed the hint button: highlight one valid swap.
  void showHint() {
    if (busy || status != GameStatus.playing) return;
    final h = engine.findHint();
    if (h != null && h.length == 2) {
      hintA = h[0];
      hintB = h[1];
      idleSeconds = 0;
      AudioService.instance.play('click', volume: 0.5);
      notifyListeners();
    }
  }

  /// Player pressed the shuffle button.
  void shuffleNow() {
    if (busy || status != GameStatus.playing) return;
    engine.shuffleBoard();
    shuffles++;
    hintA = null;
    hintB = null;
    selected = null;
    AudioService.instance.play('click');
    notifyListeners();
  }

  /// Called by the screen each frame-independent timer tick to surface hints.
  void advanceIdle(double seconds) {
    if (busy || status != GameStatus.playing) return;
    idleSeconds += seconds;
    if (idleSeconds > 4.5 && hintA == null) {
      final h = engine.findHint();
      if (h != null && h.length == 2) {
        hintA = h[0];
        hintB = h[1];
        notifyListeners();
      } else {
        idleSeconds = 0;
      }
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }
}
