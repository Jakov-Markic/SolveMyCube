import 'dart:typed_data';

import 'package:cube_core/cube_core.dart';

import '../search/coordinates.dart';
import '../search/cubie_cube.dart';
import '../search/piece_search.dart';
import '../search/staged_moves.dart';
import '../search/tables.dart';
import 'last_layer.dart';

/// The ZZ method: EOLine (orient every edge and place the front and back
/// bottom edges), then build the left and right 1×2×3 blocks with only R,
/// U and L turns, then the last layer. Because edges are oriented early,
/// the last layer needs only the 7 corner-orientation OLLs, then PLL.
///
/// EOLine and both blocks are found by search, each in its fewest moves.
/// Typical length: 50–60 moves.
class ZzSolver implements Solver {
  const ZzSolver();

  @override
  String get id => 'zz';

  static const List<int> _rul = [0, 1, 2, 3, 4, 5, 12, 13, 14];
  static _ZzTables? _tables;

  /// Every table (built on first access), for size reports.
  static Map<String, TypedData> get allTables {
    final t = _tables ??= _ZzTables();
    return {
      'eoLineDist': t.eoLineDist,
      'flipMove': t._flipMove,
      'lineMove': t._lineMove,
      'leftBlockDist': t.left.distances,
      'rightBlockDist': t.right.distances,
    };
  }

  @override
  SolveResult solve(CubeState state) => solveCubie(CubieCube.fromCubeState(state));

  SolveResult solveCubie(CubieCube start) {
    final t = _tables ??= _ZzTables();
    var cube = start;
    final stages = <(String, List<String>)>[];

    void run(String name, List<int>? moves) {
      if (moves == null) throw StateError('No moves found for $name');
      for (final m in moves) {
        cube = cube.turn(m);
      }
      stages.add((name, [for (final m in moves) faceTurnTokens[m]]));
    }

    run('EOLine', t.solveEoLine(cube));
    run('Left block', PieceSearch([t.left], _rul).solve(cube));
    run('Right block', PieceSearch([t.left, t.right], _rul, maxDepth: 24).solve(cube));
    stages.addAll(solveLastLayer(cube));
    return stagedResult(id, stages);
  }
}

class _ZzTables {
  _ZzTables() {
    const line = [Piece.edge(5), Piece.edge(7)]; // DF, DB
    _flipMove = buildMoveTable(2048, 18, (i, m) {
      final c = CubieCube.solved();
      setFlip(c, i);
      return flipOf(c.turn(m));
    });
    final lineGroup = PieceGroup(line, List.generate(18, (i) => i));
    _lineMove = buildMoveTable(576, 18, (i, m) {
      // Place DF and DB by their values; the other edges don't matter here.
      final df = i ~/ 24;
      final db = i % 24;
      if (df ~/ 2 == db ~/ 2) return i; // impossible state, never reached
      final next = _placeLine(df, db).turn(m);
      return pieceValue(next, line[0]) * 24 + pieceValue(next, line[1]);
    });
    final goal = lineGroup.encode([10, 14]); // DF home (slot 5), DB home (slot 7)
    eoLineDist = buildProductDistanceTable(2048, 576, 18, _flipMove, _lineMove, [goal]);
  }

  late final Uint16List _flipMove;
  late final Uint16List _lineMove;

  /// Edge flip × DF/DB positions: 1,179,648 entries.
  late final Int8List eoLineDist;

  final PieceGroup left = PieceGroup(
    const [Piece.corner(5), Piece.corner(6), Piece.edge(6), Piece.edge(9), Piece.edge(10)],
    ZzSolver._rul,
    ignoreEdgeFlip: true,
  );
  final PieceGroup right = PieceGroup(
    const [Piece.corner(4), Piece.corner(7), Piece.edge(4), Piece.edge(8), Piece.edge(11)],
    ZzSolver._rul,
    ignoreEdgeFlip: true,
  );

  /// A cube with DF and DB at the given values and every other edge
  /// filling the remaining slots (unflipped).
  static CubieCube _placeLine(int df, int db) {
    final c = CubieCube.solved();
    final others = [0, 1, 2, 3, 4, 6, 8, 9, 10, 11];
    var k = 0;
    for (var slot = 0; slot < 12; slot++) {
      c.eo[slot] = 0;
      if (slot == df ~/ 2) {
        c.ep[slot] = 5;
        c.eo[slot] = df % 2;
      } else if (slot == db ~/ 2) {
        c.ep[slot] = 7;
        c.eo[slot] = db % 2;
      } else {
        c.ep[slot] = others[k++];
      }
    }
    return c;
  }

  /// Fewest moves to EOLine, by walking down the exact distances.
  List<int> solveEoLine(CubieCube cube) {
    int index(CubieCube c) =>
        flipOf(c) * 576 +
        pieceValue(c, const Piece.edge(5)) * 24 +
        pieceValue(c, const Piece.edge(7));
    final moves = <int>[];
    var d = eoLineDist[index(cube)];
    while (d > 0) {
      for (var m = 0; m < 18; m++) {
        final next = cube.turn(m);
        if (eoLineDist[index(next)] == d - 1) {
          cube = next;
          moves.add(m);
          d--;
          break;
        }
      }
    }
    return moves;
  }
}
