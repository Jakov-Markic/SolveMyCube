import 'dart:typed_data';

import '../search/coordinates.dart';
import '../search/cubie_cube.dart';
import '../search/tables.dart';

/// Move and distance tables for the two-phase solver.
///
/// Phase 1 brings the cube into G1 = `<U, D, R2, L2, F2, B2>`: no twisted
/// corners, no flipped edges and the four E-slice edges in the E slice.
/// Phase 2 solves the cube inside G1.
///
/// The tables are computed, not downloaded (see `lib/algorithms/README.md`). They
/// are built once per isolate on first use; keep the solver isolate alive
/// to reuse them.
class KociembaTables {
  KociembaTables._();

  static KociembaTables? _instance;

  /// The tables, built on first access.
  static KociembaTables get instance => _instance ??= KociembaTables._build();

  static const int twistCount = 2187;
  static const int flipCount = 2048;

  /// Positions of the 4 E-slice edges among 12 slots: C(12, 4).
  static const int sliceCount = 495;
  static const int cornerPermCount = 40320;

  /// Permutation of the 8 U/D edges (phase 2).
  static const int udEdgePermCount = 40320;

  /// Permutation of the 4 E-slice edges (phase 2).
  static const int slicePermCount = 24;

  /// Phase-2 moves as indices into [faceTurnTokens]:
  /// U U2 U' D D2 D' R2 L2 F2 B2.
  static const List<int> phase2Moves = [0, 1, 2, 9, 10, 11, 4, 13, 7, 16];

  late final Uint16List twistMove;
  late final Uint16List flipMove;
  late final Uint16List sliceMove;
  late final Uint16List cornerPermMove; // phase-2 moves only
  late final Uint16List udEdgePermMove; // phase-2 moves only
  late final Uint16List slicePermMove; // phase-2 moves only

  /// Phase-1 distance lower bounds: slice × twist and slice × flip.
  late final Int8List sliceTwistDist;
  late final Int8List sliceFlipDist;

  /// Phase-2 distance lower bounds: slice order × corners and × U/D edges.
  late final Int8List sliceCornerDist;
  late final Int8List sliceEdgeDist;

  /// Slice coordinate of the solved cube.
  late final int sliceSolved;

  /// Every table, for size reports and checksums.
  Map<String, TypedData> get allTables => {
    'twistMove': twistMove,
    'flipMove': flipMove,
    'sliceMove': sliceMove,
    'cornerPermMove': cornerPermMove,
    'udEdgePermMove': udEdgePermMove,
    'slicePermMove': slicePermMove,
    'sliceTwistDist': sliceTwistDist,
    'sliceFlipDist': sliceFlipDist,
    'sliceCornerDist': sliceCornerDist,
    'sliceEdgeDist': sliceEdgeDist,
  };

  factory KociembaTables._build() {
    final t = KociembaTables._();
    t.sliceSolved = sliceOf(CubieCube.solved());
    t.twistMove = buildMoveTable(twistCount, 18, (i, m) {
      final c = CubieCube.solved();
      setTwist(c, i);
      return twistOf(c.turn(m));
    });
    t.flipMove = buildMoveTable(flipCount, 18, (i, m) {
      final c = CubieCube.solved();
      setFlip(c, i);
      return flipOf(c.turn(m));
    });
    t.sliceMove = buildMoveTable(sliceCount, 18, (i, m) {
      final c = CubieCube.solved();
      setSlice(c, i);
      return sliceOf(c.turn(m));
    });
    t.cornerPermMove = _phase2MoveTable(
      cornerPermCount,
      (c, i) => c.cp.setAll(0, permUnrank(i, 8)),
      (c) => permRank(c.cp),
    );
    t.udEdgePermMove = _phase2MoveTable(
      udEdgePermCount,
      (c, i) => c.ep.setAll(0, permUnrank(i, 8)),
      (c) => permRank(c.ep.sublist(0, 8)),
    );
    t.slicePermMove = _phase2MoveTable(
      slicePermCount,
      (c, i) => c.ep.setAll(8, [for (final p in permUnrank(i, 4)) p + 8]),
      slicePermOf,
    );

    t.sliceTwistDist = buildProductDistanceTable(
      sliceCount,
      twistCount,
      18,
      t.sliceMove,
      t.twistMove,
      [t.sliceSolved * twistCount],
    );
    t.sliceFlipDist = buildProductDistanceTable(
      sliceCount,
      flipCount,
      18,
      t.sliceMove,
      t.flipMove,
      [t.sliceSolved * flipCount],
    );
    t.sliceCornerDist = buildProductDistanceTable(
      slicePermCount,
      cornerPermCount,
      10,
      t.slicePermMove,
      t.cornerPermMove,
      [0],
    );
    t.sliceEdgeDist = buildProductDistanceTable(
      slicePermCount,
      udEdgePermCount,
      10,
      t.slicePermMove,
      t.udEdgePermMove,
      [0],
    );
    return t;
  }

  /// Order of the E-slice edges in slots 8–11 (valid in phase 2), 0..23.
  static int slicePermOf(CubieCube c) => permRank([for (var i = 8; i < 12; i++) c.ep[i] - 8]);

  static Uint16List _phase2MoveTable(
    int size,
    void Function(CubieCube, int) set,
    int Function(CubieCube) get,
  ) {
    return buildMoveTable(size, phase2Moves.length, (i, m) {
      final c = CubieCube.solved();
      set(c, i);
      return get(c.turn(phase2Moves[m]));
    });
  }
}
