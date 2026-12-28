import 'dart:typed_data';

import 'package:cube_core/cube_core.dart';

import '../search/cubie_cube.dart';
import '../search/piece_search.dart';
import '../search/staged_moves.dart';
import 'last_layer.dart';

/// CFOP as speedcubers do it: Cross on the bottom, the four First-Two-Layer
/// pairs one by one, then OLL and PLL from the standard algorithm sets.
///
/// The cross and each pair are found by search, so each is done in its
/// fewest moves; the last layer uses one algorithm per step (two when a
/// case is missing from the set). Typical length: 55–65 moves.
class CfopSolver implements Solver {
  const CfopSolver();

  @override
  String get id => 'cfop';

  /// Face turns allowed in the cross and F2L stages.
  static final List<int> _allTurns = List.generate(18, (i) => i);

  /// The F2L slots as (corner, edge): front-right, front-left, back-left,
  /// back-right.
  static const List<(int, int)> _slots = [(4, 8), (5, 9), (6, 10), (7, 11)];
  static const List<String> _slotNames = ['FR', 'FL', 'BL', 'BR'];

  static _CfopTables? _tables;

  /// Every table (built on first access), for size reports.
  static Map<String, TypedData> get allTables {
    final t = _tables ??= _CfopTables();
    return {
      'crossDist': t.cross.distances,
      for (var i = 0; i < 4; i++) 'pair${_slotNames[i]}Dist': t.pairs[i].distances,
    };
  }

  @override
  SolveResult solve(CubeState state) => solveCubie(CubieCube.fromCubeState(state));

  SolveResult solveCubie(CubieCube start) {
    final t = _tables ??= _CfopTables();
    var cube = start;
    final stages = <(String, List<String>)>[];

    void run(String name, List<int>? moves) {
      if (moves == null) throw StateError('No moves found for $name');
      for (final m in moves) {
        cube = cube.turn(m);
      }
      stages.add((name, [for (final m in moves) faceTurnTokens[m]]));
    }

    run('Cross', PieceSearch([t.cross], _allTurns).solve(cube));

    final solved = <PieceGroup>[t.cross];
    final remaining = [0, 1, 2, 3];
    while (remaining.isNotEmpty) {
      // Solve whichever pair is quickest next, keeping everything done.
      List<int>? best;
      var bestSlot = -1;
      for (final slot in remaining) {
        final maxDepth = best == null ? 14 : best.length - 1;
        final moves = PieceSearch(
          [...solved, t.pairs[slot]],
          _allTurns,
          maxDepth: maxDepth,
        ).solve(cube);
        if (moves != null && (best == null || moves.length < best.length)) {
          best = moves;
          bestSlot = slot;
        }
      }
      if (best == null) throw StateError('No F2L pair found');
      run('F2L ${_slotNames[bestSlot]}', best);
      solved.add(t.pairs[bestSlot]);
      remaining.remove(bestSlot);
    }

    stages.addAll(solveLastLayer(cube));
    return stagedResult(id, stages);
  }
}

/// Distance tables for the cross (4 bottom edges, 331,776 entries) and
/// each F2L pair (576 entries each).
class _CfopTables {
  _CfopTables()
    : cross = PieceGroup(const [
        Piece.edge(4),
        Piece.edge(5),
        Piece.edge(6),
        Piece.edge(7),
      ], CfopSolver._allTurns),
      pairs = [
        for (final (c, e) in CfopSolver._slots)
          PieceGroup([Piece.corner(c), Piece.edge(e)], CfopSolver._allTurns),
      ];

  final PieceGroup cross;
  final List<PieceGroup> pairs;
}
