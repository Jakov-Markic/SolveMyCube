import 'package:cube_core/cube_core.dart';

import '../search/coordinates.dart';
import '../search/cubie_cube.dart';
import '../search/staged_moves.dart';
import 'kociemba_tables.dart';

/// Herbert Kociemba's two-phase algorithm: short solutions (usually 19–22
/// moves) found in well under a second once the tables are built.
///
/// Phase 1 reaches the subgroup `<U, D, R2, L2, F2, B2>`; phase 2 finishes
/// inside it. The search keeps looking for shorter solutions until
/// [targetLength] is reached or [timeLimit] has passed.
class KociembaSolver implements Solver {
  const KociembaSolver({
    this.targetLength = 20,
    this.maxLength = 30,
    this.timeLimit = const Duration(milliseconds: 500),
  });

  /// Stop as soon as a solution this short is found.
  final int targetLength;

  /// Longest solution accepted.
  final int maxLength;

  /// Time spent improving a solution after the first one is found.
  final Duration timeLimit;

  @override
  String get id => 'kociemba';

  @override
  SolveResult solve(CubeState state) {
    final cube = CubieCube.fromCubeState(state);
    return solveCubie(cube);
  }

  SolveResult solveCubie(CubieCube cube) {
    if (cube.isSolved) return SolveResult(solverId: id, moves: const []);
    final search = _Search(KociembaTables.instance, cube, this);
    final best = search.run();
    if (best == null) {
      throw StateError('No solution within $maxLength moves');
    }
    return stagedResult(id, [('Phase 1', best.$1), ('Phase 2', best.$2)]);
  }
}

class _Search {
  _Search(this.t, this.cube, this.options)
    : twist = twistOf(cube),
      flip = flipOf(cube),
      slice = sliceOf(cube);

  final KociembaTables t;
  final CubieCube cube;
  final KociembaSolver options;
  final int twist;
  final int flip;
  final int slice;

  final List<int> _p1 = List.filled(32, 0);
  final List<int> _p2 = List.filled(32, 0);
  (List<int>, List<int>)? _best;
  late int _limit; // longest total length still accepted
  final Stopwatch _clock = Stopwatch();
  bool _stop = false;

  (List<String>, List<String>)? run() {
    _limit = options.maxLength;
    _clock.start();
    for (var depth = 0; depth <= _limit && !_stop; depth++) {
      _phase1(twist, flip, slice, depth, 0, -1);
    }
    final best = _best;
    if (best == null) return null;
    return (
      [for (final m in best.$1) faceTurnTokens[m]],
      [for (final m in best.$2) faceTurnTokens[m]],
    );
  }

  int _h1(int tw, int fl, int sl) {
    final a = t.sliceTwistDist[sl * KociembaTables.twistCount + tw];
    final b = t.sliceFlipDist[sl * KociembaTables.flipCount + fl];
    return a > b ? a : b;
  }

  void _phase1(int tw, int fl, int sl, int depthLeft, int n, int lastFace) {
    if (_stop) return;
    final h = _h1(tw, fl, sl);
    if (h > depthLeft) return;
    if (depthLeft == 0) {
      // Here h == 0, so the cube is in G1. A phase-1 solution that ends in
      // a phase-2 move would just be a longer version of a shorter one.
      if (n > 0 && _isPhase2Move(_p1[n - 1])) return;
      _startPhase2(n);
      return;
    }
    for (var face = 0; face < 6; face++) {
      if (face == lastFace || face == lastFace - 3) continue; // see _skip
      for (var k = 0; k < 3; k++) {
        final m = 3 * face + k;
        _p1[n] = m;
        _phase1(
          t.twistMove[tw * 18 + m],
          t.flipMove[fl * 18 + m],
          t.sliceMove[sl * 18 + m],
          depthLeft - 1,
          n + 1,
          face,
        );
        if (_stop) return;
      }
    }
  }

  static bool _isPhase2Move(int m) => m ~/ 3 == 0 || m ~/ 3 == 3 || m % 3 == 1;

  void _startPhase2(int n1) {
    if (_clock.elapsed > options.timeLimit && _best != null) {
      _stop = true;
      return;
    }
    var c = cube;
    for (var i = 0; i < n1; i++) {
      c = c.turn(_p1[i]);
    }
    final cp = permRank(c.cp);
    final ep = permRank(c.ep.sublist(0, 8));
    final sp = KociembaTables.slicePermOf(c);
    final lastFace = n1 > 0 ? _p1[n1 - 1] ~/ 3 : -1;
    final maxDepth2 = _limit - n1;
    for (var d = 0; d <= maxDepth2; d++) {
      if (_phase2(cp, ep, sp, d, 0, lastFace)) {
        _best = (_p1.sublist(0, n1), _p2.sublist(0, d));
        _limit = n1 + d - 1;
        if (n1 + d <= options.targetLength) _stop = true;
        return;
      }
    }
  }

  bool _phase2(int cp, int ep, int sp, int depthLeft, int n, int lastFace) {
    final a = t.sliceCornerDist[sp * KociembaTables.cornerPermCount + cp];
    final b = t.sliceEdgeDist[sp * KociembaTables.udEdgePermCount + ep];
    final h = a > b ? a : b;
    if (h > depthLeft) return false;
    if (depthLeft == 0) return true; // h == 0 means solved
    for (var i = 0; i < 10; i++) {
      final m = KociembaTables.phase2Moves[i];
      final face = m ~/ 3;
      if (face == lastFace || face == lastFace - 3) continue;
      _p2[n] = m;
      if (_phase2(
        t.cornerPermMove[cp * 10 + i],
        t.udEdgePermMove[ep * 10 + i],
        t.slicePermMove[sp * 10 + i],
        depthLeft - 1,
        n + 1,
        face,
      )) {
        return true;
      }
    }
    return false;
  }
}
