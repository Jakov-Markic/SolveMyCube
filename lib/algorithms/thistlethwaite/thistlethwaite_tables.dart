import 'dart:typed_data';

import '../search/coordinates.dart';
import '../search/cubie_cube.dart';
import '../search/tables.dart';

/// Exact distance tables for Thistlethwaite's four phases. Each phase moves
/// the cube into a smaller group, using fewer kinds of turns:
///
/// | Phase | Goal                                           | Turns allowed     |
/// |-------|------------------------------------------------|-------------------|
/// | 1     | every edge oriented                            | all 18            |
/// | 2     | corners oriented, E-slice edges in the E slice | no F, B quarters  |
/// | 3     | solvable with half turns only                  | U, D, and halves  |
/// | 4     | solved                                         | half turns only   |
///
/// Every table is exact, so each phase is solved in its fewest moves by
/// walking down the distances.
class ThistlethwaiteTables {
  ThistlethwaiteTables._();

  static ThistlethwaiteTables? _instance;

  /// The tables, built on first access.
  static ThistlethwaiteTables get instance => _instance ??= ThistlethwaiteTables._build();

  /// Turns per phase, as indices into [faceTurnTokens].
  static const List<List<int>> phaseMoves = [
    [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17],
    [0, 1, 2, 3, 4, 5, 7, 9, 10, 11, 12, 13, 14, 16],
    [0, 1, 2, 4, 7, 9, 10, 11, 13, 16],
    [1, 4, 7, 10, 13, 16],
  ];

  /// Edge pieces of the M slice (UF, UB, DF, DB) and the S slice (UR, UL,
  /// DR, DL), in Kociemba edge numbering.
  static const List<int> mSliceEdges = [1, 3, 5, 7];
  static const List<int> sSliceEdges = [0, 2, 4, 6];

  static const int mSliceCount = 70; // C(8, 4)
  static const int edgePermCount = 13824; // 24^3

  late final Int8List phase1Dist; // flip
  late final Int8List phase2Dist; // twist × slice
  late final Int8List phase3Dist; // corner perm × M-edge positions
  late final Int8List phase4Dist; // half-turn corner perm × edge perm

  late final Uint16List _twistMove;
  late final Uint16List _flipMove;
  late final Uint16List _sliceMove;
  late final Uint16List _cornerMove;
  late final Uint16List _mSliceMove;
  late final Uint16List _halfCornerMove;
  late final Uint16List _edgePermMove;

  /// Corner permutations reachable with half turns (96 of them), as
  /// permutation ranks, and the reverse lookup.
  late final List<int> _halfTurnCorners;
  late final Map<int, int> _halfTurnIndex;

  late final int _sliceSolved;

  Map<String, TypedData> get allTables => {
    'phase1Dist': phase1Dist,
    'phase2Dist': phase2Dist,
    'phase3Dist': phase3Dist,
    'phase4Dist': phase4Dist,
    'twistMove': _twistMove,
    'flipMove': _flipMove,
    'sliceMove': _sliceMove,
    'cornerMove': _cornerMove,
    'mSliceMove': _mSliceMove,
    'halfCornerMove': _halfCornerMove,
    'edgePermMove': _edgePermMove,
  };

  factory ThistlethwaiteTables._build() {
    final t = ThistlethwaiteTables._();
    final p1 = phaseMoves[0];
    final p2 = phaseMoves[1];
    final p3 = phaseMoves[2];
    final p4 = phaseMoves[3];

    // Phase 1: edge flip.
    t._flipMove = buildMoveTable(2048, p1.length, (i, m) {
      final c = CubieCube.solved();
      setFlip(c, i);
      return flipOf(c.turn(p1[m]));
    });
    t.phase1Dist = buildDistanceTable(2048, p1.length, [
      0,
    ], (s, m) => t._flipMove[s * p1.length + m]);

    // Phase 2: corner twist × E-slice edge positions.
    t._sliceSolved = sliceOf(CubieCube.solved());
    t._twistMove = buildMoveTable(2187, p2.length, (i, m) {
      final c = CubieCube.solved();
      setTwist(c, i);
      return twistOf(c.turn(p2[m]));
    });
    t._sliceMove = buildMoveTable(495, p2.length, (i, m) {
      final c = CubieCube.solved();
      setSlice(c, i);
      return sliceOf(c.turn(p2[m]));
    });
    t.phase2Dist = buildProductDistanceTable(2187, 495, p2.length, t._twistMove, t._sliceMove, [
      t._sliceSolved,
    ]);

    // Half-turn corner group: breadth-first from the identity.
    final halfTurn = <int>{permRank(CubieCube.solved().cp)};
    var frontier = [CubieCube.solved()];
    while (frontier.isNotEmpty) {
      final next = <CubieCube>[];
      for (final c in frontier) {
        for (final m in p4) {
          final n = c.turn(m);
          if (halfTurn.add(permRank(n.cp))) next.add(n);
        }
      }
      frontier = next;
    }
    t._halfTurnCorners = halfTurn.toList()..sort();
    t._halfTurnIndex = {
      for (var i = 0; i < t._halfTurnCorners.length; i++) t._halfTurnCorners[i]: i,
    };

    // Phase 3: corner permutation × which 4 of the 8 U/D slots hold M edges.
    t._cornerMove = buildMoveTable(40320, p3.length, (i, m) {
      final c = CubieCube.solved();
      c.cp.setAll(0, permUnrank(i, 8));
      return permRank(c.turn(p3[m]).cp);
    });
    t._mSliceMove = buildMoveTable(mSliceCount, p3.length, (i, m) {
      final c = CubieCube.solved();
      _setMSlice(c, i);
      return mSliceOf(c.turn(p3[m]));
    });
    final mGoal = mSliceOf(CubieCube.solved());
    t.phase3Dist = buildProductDistanceTable(
      40320,
      mSliceCount,
      p3.length,
      t._cornerMove,
      t._mSliceMove,
      [for (final h in t._halfTurnCorners) h * mSliceCount + mGoal],
    );

    // Phase 4: half-turn corner permutation × edge order inside each slice.
    t._halfCornerMove = buildMoveTable(t._halfTurnCorners.length, p4.length, (i, m) {
      final c = CubieCube.solved();
      c.cp.setAll(0, permUnrank(t._halfTurnCorners[i], 8));
      return t._halfTurnIndex[permRank(c.turn(p4[m]).cp)]!;
    });
    t._edgePermMove = buildMoveTable(edgePermCount, p4.length, (i, m) {
      final c = CubieCube.solved();
      _setEdgePerm(c, i);
      return edgePermOf(c.turn(p4[m]));
    });
    final solvedCorner = t._halfTurnIndex[permRank(CubieCube.solved().cp)]!;
    t.phase4Dist = buildProductDistanceTable(
      t._halfTurnCorners.length,
      edgePermCount,
      p4.length,
      t._halfCornerMove,
      t._edgePermMove,
      [solvedCorner * edgePermCount + edgePermOf(CubieCube.solved())],
    );
    return t;
  }

  /// Distance of [c] from the goal of [phase] (0-based), or -1 when [c]
  /// is not inside the group the phase starts from.
  int distance(int phase, CubieCube c) => switch (phase) {
    0 => phase1Dist[flipOf(c)],
    1 => phase2Dist[twistOf(c) * 495 + sliceOf(c)],
    2 => phase3Dist[permRank(c.cp) * mSliceCount + mSliceOf(c)],
    _ => switch (_halfTurnIndex[permRank(c.cp)]) {
      null => -1,
      final h => phase4Dist[h * edgePermCount + edgePermOf(c)],
    },
  };

  /// Which 4 of the 8 U/D edge slots hold M-slice edges, 0..69.
  static int mSliceOf(CubieCube c) =>
      combinationRank([for (var i = 0; i < 8; i++) mSliceEdges.contains(c.ep[i])]);

  static void _setMSlice(CubieCube c, int index) {
    final inM = combinationUnrank(index, 8, 4);
    var nextM = 0;
    var nextS = 0;
    for (var i = 0; i < 8; i++) {
      c.ep[i] = inM[i] ? mSliceEdges[nextM++] : sSliceEdges[nextS++];
    }
  }

  /// Order of the edges inside the M, S and E slices (valid in phase 4).
  static int edgePermOf(CubieCube c) {
    int rank(List<int> slots, List<int> pieces) =>
        permRank([for (final s in slots) pieces.indexOf(c.ep[s])]);
    const eSlice = [8, 9, 10, 11];
    return (rank(mSliceEdges, mSliceEdges) * 24 + rank(sSliceEdges, sSliceEdges)) * 24 +
        rank(eSlice, eSlice);
  }

  static void _setEdgePerm(CubieCube c, int index) {
    const eSlice = [8, 9, 10, 11];
    final e = permUnrank(index % 24, 4);
    final s = permUnrank(index ~/ 24 % 24, 4);
    final m = permUnrank(index ~/ 576, 4);
    for (var k = 0; k < 4; k++) {
      c.ep[mSliceEdges[k]] = mSliceEdges[m[k]];
      c.ep[sSliceEdges[k]] = sSliceEdges[s[k]];
      c.ep[eSlice[k]] = eSlice[e[k]];
    }
  }
}
