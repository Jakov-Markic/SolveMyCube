// WIP solver, to be replaced by a real two-phase port (roadmap P1-5).
// ignore_for_file: constant_identifier_names
import '../../core/log.dart';
import 'package:flutter/material.dart';
import '../rubik_cube.dart';

export 'kociemba.dart' show solveKociemba;

// Constants
class KociembaConstants {
  static const int N_CORNER = 8;
  static const int N_EDGE = 12;
  static const int N_MOVE = 18;

  // dart format off
  static const List<String> MOVE_NAMES = [
    'U', 'U2', "U'",  'D', 'D2', "D'",  'R', 'R2', "R'",
    'L', 'L2', "L'",  'F', 'F2', "F'",  'B', 'B2', "B'",
  ];
  // dart format on

  // Phase 2 moves: U, D, R2, L2, F2, B2
  static const List<int> PHASE2_MOVES = [0, 1, 2, 4, 6, 7, 8, 10, 12, 13, 14, 16];
}

/// Quarter turns as cycles, index `face * 2 + (clockwise ? 0 : 1)` with faces
/// U, D, R, L, F, B: corner slots, the slot each takes its piece from and the
/// twist added, then the same for edges.
// dart format off
const List<(List<int>, List<int>, List<int>, List<int>, List<int>, List<int>)> _quarterTurns = [
  ([0, 1, 2, 3], [1, 2, 3, 0], [0, 0, 0, 0],   [0, 1, 2, 3],  [1, 2, 3, 0],  [0, 0, 0, 0]), // U
  ([0, 1, 2, 3], [3, 0, 1, 2], [0, 0, 0, 0],   [0, 1, 2, 3],  [3, 0, 1, 2],  [0, 0, 0, 0]), // U'
  ([4, 5, 6, 7], [5, 6, 7, 4], [0, 0, 0, 0],   [4, 5, 6, 7],  [5, 6, 7, 4],  [0, 0, 0, 0]), // D
  ([4, 5, 6, 7], [7, 4, 5, 6], [0, 0, 0, 0],   [4, 5, 6, 7],  [7, 4, 5, 6],  [0, 0, 0, 0]), // D'
  ([0, 3, 7, 4], [3, 7, 4, 0], [2, 1, 2, 1],   [0, 9, 4, 11], [9, 4, 11, 0], [1, 1, 1, 1]), // R
  ([0, 3, 7, 4], [4, 0, 3, 7], [1, 2, 1, 2],   [0, 9, 4, 11], [11, 0, 9, 4], [1, 1, 1, 1]), // R'
  ([1, 5, 6, 2], [5, 6, 2, 1], [2, 1, 2, 1],   [2, 8, 6, 10], [8, 6, 10, 2], [1, 1, 1, 1]), // L
  ([1, 5, 6, 2], [2, 1, 5, 6], [1, 2, 1, 2],   [2, 8, 6, 10], [10, 2, 8, 6], [1, 1, 1, 1]), // L'
  ([0, 1, 5, 4], [1, 5, 4, 0], [1, 2, 1, 2],   [1, 8, 5, 9],  [8, 5, 9, 1],  [1, 1, 1, 1]), // F
  ([0, 1, 5, 4], [4, 0, 1, 5], [2, 1, 2, 1],   [1, 8, 5, 9],  [9, 1, 8, 5],  [1, 1, 1, 1]), // F'
  ([2, 3, 7, 6], [3, 7, 6, 2], [1, 2, 1, 2],   [3, 11, 7, 10], [11, 7, 10, 3], [1, 1, 1, 1]), // B
  ([2, 3, 7, 6], [6, 2, 3, 7], [2, 1, 2, 1],   [3, 11, 7, 10], [10, 3, 11, 7], [1, 1, 1, 1]), // B'
];

/// Facelets of the 8 corners (URF, UFL, ULB, UBR, DFR, DLF, DBL, DRB) and the
/// 12 edges (UR, UF, UL, UB, DR, DF, DL, DB, FR, FL, BL, BR) in grid terms.
const List<(Face, int, int, Face, int, int, Face, int, int)> _cornerFacelets = [
  (Face.U, 0, 0,  Face.F, 0, 2,  Face.R, 0, 0),
  (Face.U, 0, 2,  Face.F, 0, 0,  Face.L, 0, 2),
  (Face.U, 2, 2,  Face.L, 0, 0,  Face.B, 0, 2),
  (Face.U, 2, 0,  Face.B, 0, 0,  Face.R, 0, 2),
  (Face.D, 0, 0,  Face.F, 2, 2,  Face.R, 2, 0),
  (Face.D, 0, 2,  Face.F, 2, 0,  Face.L, 2, 2),
  (Face.D, 2, 2,  Face.L, 2, 0,  Face.B, 2, 2),
  (Face.D, 2, 0,  Face.B, 2, 0,  Face.R, 2, 2),
];
const List<(Face, int, int, Face, int, int)> _edgeFacelets = [
  (Face.U, 0, 1,  Face.R, 0, 1),  (Face.U, 1, 2,  Face.F, 0, 1),
  (Face.U, 2, 1,  Face.L, 0, 1),  (Face.U, 1, 0,  Face.B, 0, 1),
  (Face.D, 0, 1,  Face.R, 2, 1),  (Face.D, 1, 2,  Face.F, 2, 1),
  (Face.D, 2, 1,  Face.L, 2, 1),  (Face.D, 1, 0,  Face.B, 2, 1),
  (Face.F, 1, 2,  Face.R, 1, 0),  (Face.F, 1, 0,  Face.L, 1, 2),
  (Face.L, 1, 0,  Face.B, 1, 2),  (Face.B, 1, 0,  Face.R, 1, 2),
];

/// Colour indices (0 U, 1 R, 2 F, 3 D, 4 L, 5 B) of each solved corner / edge.
const List<List<int>> _cornerColors = [
  [0, 2, 1], [0, 2, 4], [0, 4, 5], [0, 5, 1], [3, 2, 1], [3, 2, 4], [3, 4, 5], [3, 5, 1],
];
const List<List<int>> _edgeColors = [
  [0, 1], [0, 2], [0, 4], [0, 5], [3, 1], [3, 2], [3, 4], [3, 5], [2, 1], [2, 4], [4, 5], [5, 1],
];
// dart format on

// Kociemba Cube Representation
class KociembaCube {
  List<int> cornerPerm;
  List<int> cornerOrient;
  List<int> edgePerm;
  List<int> edgeOrient;

  KociembaCube({
    required this.cornerPerm,
    required this.cornerOrient,
    required this.edgePerm,
    required this.edgeOrient,
  });

  factory KociembaCube.solved() => KociembaCube(
    cornerPerm: List.generate(8, (i) => i),
    cornerOrient: List.filled(8, 0, growable: true),
    edgePerm: List.generate(12, (i) => i),
    edgeOrient: List.filled(12, 0, growable: true),
  );

  KociembaCube clone() => KociembaCube(
    cornerPerm: List.from(cornerPerm),
    cornerOrient: List.from(cornerOrient),
    edgePerm: List.from(edgePerm),
    edgeOrient: List.from(edgeOrient),
  );

  /// Applies move `face * 3 + power`: power 0 clockwise, 1 half, 2 prime.
  void applyMove(int move) {
    final int face = move ~/ 3;
    final int power = move % 3;

    for (int i = 0; i < (power == 1 ? 2 : 1); i++) {
      _applyQuarterTurn(_quarterTurns[face * 2 + (power == 2 ? 1 : 0)]);
    }
  }

  void _applyQuarterTurn((List<int>, List<int>, List<int>, List<int>, List<int>, List<int>) t) {
    final (cSlots, cFrom, cTwist, eSlots, eFrom, eFlip) = t;
    final List<int> cp = List.of(cornerPerm), co = List.of(cornerOrient);
    final List<int> ep = List.of(edgePerm), eo = List.of(edgeOrient);

    for (int i = 0; i < 4; i++) {
      cornerPerm[cSlots[i]] = cp[cFrom[i]];
      cornerOrient[cSlots[i]] = (co[cFrom[i]] + cTwist[i]) % 3;
      edgePerm[eSlots[i]] = ep[eFrom[i]];
      edgeOrient[eSlots[i]] = (eo[eFrom[i]] + eFlip[i]) % 2;
    }
  }

  bool isSolved() {
    for (int i = 0; i < 12; i++) {
      final bool cornerOff = i < 8 && (cornerPerm[i] != i || cornerOrient[i] != 0);

      if (cornerOff || edgePerm[i] != i || edgeOrient[i] != 0) return false;
    }
    return true;
  }

  /// Phase 1 is complete when every piece is oriented.
  bool isPhase1Complete() {
    for (int i = 0; i < 12; i++) {
      if ((i < 8 && cornerOrient[i] != 0) || edgeOrient[i] != 0) return false;
    }
    return true;
  }
}

// Convert RubiksCube to KociembaCube
extension KociembaCubeConversion on RubiksCube {
  KociembaCube toKociembaCube() {
    // Map centre colours to indices 0-5 in U, R, F, D, L, B order.
    final List<Face> faces = [Face.U, Face.R, Face.F, Face.D, Face.L, Face.B];
    final Map<Color, int> colorMap = {
      for (int i = 0; i < faces.length; i++) getCenterColor(faces[i]): i,
    };
    final KociembaCube cube = KociembaCube.solved();

    for (int i = 0; i < 8; i++) {
      final (f1, r1, c1, f2, r2, c2, f3, r3, c3) = _cornerFacelets[i];

      _extractCorner(cube, i, f1, r1, c1, f2, r2, c2, f3, r3, c3, colorMap);
    }
    for (int i = 0; i < 12; i++) {
      final (f1, r1, c1, f2, r2, c2) = _edgeFacelets[i];

      _extractEdge(cube, i, f1, r1, c1, f2, r2, c2, colorMap);
    }
    return cube;
  }

  // dart format off
  void _extractCorner(KociembaCube cube, int index, Face f1, int r1, int c1, Face f2, int r2, int c2,
      Face f3, int r3, int c3, Map<Color, int> colorMap) {
    // dart format on
    final int idx1 = colorMap[grid[f1.index][r1][c1]]!;
    final int idx2 = colorMap[grid[f2.index][r2][c2]]!;
    final int idx3 = colorMap[grid[f3.index][r3][c3]]!;
    final Set<int> current = {idx1, idx2, idx3};
    bool isUD(int idx) => idx == 0 || idx == 3;

    for (int i = 0; i < 8; i++) {
      final Set<int> target = _cornerColors[i].toSet();

      if (!target.containsAll(current) || !current.containsAll(target)) continue;
      cube.cornerPerm[index] = i;
      // Twist = which sticker carries the U/D colour.
      if (isUD(idx1)) {
        cube.cornerOrient[index] = 0;
      } else if (isUD(idx2)) {
        cube.cornerOrient[index] = 1;
      } else if (isUD(idx3)) {
        cube.cornerOrient[index] = 2;
      }
      break;
    }
  }

  // dart format off
  void _extractEdge(KociembaCube cube, int index, Face f1, int r1, int c1, Face f2, int r2, int c2,
      Map<Color, int> colorMap) {
    // dart format on
    final int idx1 = colorMap[grid[f1.index][r1][c1]]!;
    final int idx2 = colorMap[grid[f2.index][r2][c2]]!;
    final Set<int> current = {idx1, idx2};

    for (int i = 0; i < 12; i++) {
      final Set<int> target = _edgeColors[i].toSet();

      if (!target.containsAll(current) || !current.containsAll(target)) continue;
      cube.edgePerm[index] = i;
      // Flipped unless the U/D-coloured sticker sits on the U or D face.
      final Face? udFace = (idx1 == 0 || idx1 == 3)
          ? f1
          : (idx2 == 0 || idx2 == 3)
          ? f2
          : null;

      if (udFace != null) cube.edgeOrient[index] = (udFace == Face.U || udFace == Face.D) ? 0 : 1;
      break;
    }
  }
}

// Two-Phase Kociemba Solver (Fixed)
class KociembaSolver {
  static const int PHASE1_MAX_DEPTH = 12; // phase 1: orient all pieces
  static const int PHASE2_MAX_DEPTH = 18; // phase 2: permute all pieces
  static const int TIMEOUT_MS = 30000; // per depth, in milliseconds

  String solve(RubiksCube cube) {
    try {
      final stopwatch = Stopwatch()..start();
      final KociembaCube kCube = cube.toKociembaCube();

      logDebug("Starting Two-Phase Kociemba Solver...");
      if (kCube.isSolved()) return "";

      // PHASE 1: orient all pieces (all moves allowed).
      logDebug("Phase 1: Orienting pieces...");
      final List<String>? phase1Solution = _phase1Search(kCube);

      if (phase1Solution == null) {
        logDebug("Phase 1 failed - no solution found. Trying direct solve...");
        return _directSolve(kCube);
      }
      for (final move in phase1Solution) {
        kCube.applyMove(_moveStringToIndex(move));
      }
      logDebug(
        "Phase 1 complete: ${phase1Solution.length} moves, ${stopwatch.elapsedMilliseconds}ms",
      );
      if (!kCube.isPhase1Complete()) {
        logDebug("Phase 1 verification failed!");
        return '';
      }

      // PHASE 2: permute all pieces.
      logDebug("Phase 2: Permuting pieces...");
      final List<String>? phase2Solution = _phase2Search(kCube);

      if (phase2Solution == null) {
        logDebug("Phase 2 failed - no solution found");
        return '';
      }
      logDebug(
        "Phase 2 complete: ${phase2Solution.length} moves, ${stopwatch.elapsedMilliseconds}ms",
      );

      final List<String> fullSolution = [...phase1Solution, ...phase2Solution];

      logDebug(
        "Full solution found: ${fullSolution.length} moves in ${stopwatch.elapsedMilliseconds}ms",
      );
      return fullSolution.join(' ');
    } catch (e, stack) {
      logDebug('Kociemba error: $e');
      logDebug('Stack trace: $stack');
      return '';
    }
  }

  /// True when [face] after [lastFace] is redundant: the same face, or its
  /// opposite (faces come in pairs U/D, R/L, F/B, so the opposite is `face ^ 1`).
  static bool _skipFace(int face, int lastFace) => face == lastFace || (face ^ 1) == lastFace;

  // Fallback: direct solve if phase 1 fails
  String _directSolve(KociembaCube cube) {
    logDebug("Attempting direct solve...");
    for (int depth = 1; depth <= 20; depth++) {
      logDebug("  Direct search depth $depth...");
      final stopwatch = Stopwatch()..start();
      final List<String>? result = _idaSearchDirect(cube, depth, [], -1);

      stopwatch.stop();
      if (result != null && result.isNotEmpty) {
        logDebug("Direct solution found: ${result.length} moves");
        return result.join(' ');
      }
      if (stopwatch.elapsedMilliseconds > TIMEOUT_MS) {
        logDebug("Direct search timeout at depth $depth");
        break;
      }
    }
    return '';
  }

  List<String>? _idaSearchDirect(KociembaCube cube, int depth, List<String> path, int lastFace) {
    if (depth == 0) return cube.isSolved() ? path : null;

    // Simple heuristic: a move fixes at most about 3 pieces.
    int misplaced = 0;

    for (int i = 0; i < 12; i++) {
      if (i < 8 && (cube.cornerPerm[i] != i || cube.cornerOrient[i] != 0)) misplaced++;
      if (cube.edgePerm[i] != i || cube.edgeOrient[i] != 0) misplaced++;
    }
    if ((misplaced + 2) ~/ 3 > depth) return null;

    for (int move = 0; move < KociembaConstants.N_MOVE; move++) {
      if (_skipFace(move ~/ 3, lastFace)) continue;
      final List<String>? result = _idaSearchDirect(cube.clone()..applyMove(move), depth - 1, [
        ...path,
        KociembaConstants.MOVE_NAMES[move],
      ], move ~/ 3);

      if (result != null) return result;
    }
    return null;
  }

  /// Iterative deepening from depth 1 to [maxDepth], giving up when one depth
  /// takes longer than [TIMEOUT_MS].
  List<String>? _deepen(String phase, int maxDepth, List<String>? Function(int depth) search) {
    for (int depth = 1; depth <= maxDepth; depth++) {
      logDebug("  $phase: searching depth $depth...");
      final stopwatch = Stopwatch()..start();
      final List<String>? result = search(depth);

      stopwatch.stop();
      if (result != null) return result;
      if (stopwatch.elapsedMilliseconds > TIMEOUT_MS) {
        logDebug("  $phase timeout at depth $depth");
        return null;
      }
    }
    return null;
  }

  // PHASE 1: Orient all pieces (use ALL moves, not just R/L/F/B)
  List<String>? _phase1Search(KociembaCube cube) {
    if (cube.isPhase1Complete()) return [];
    return _deepen('Phase 1', PHASE1_MAX_DEPTH, (d) => _idaSearchPhase1(cube, d, [], -1));
  }

  List<String>? _idaSearchPhase1(KociembaCube cube, int depth, List<String> path, int lastFace) {
    if (depth == 0) return cube.isPhase1Complete() ? path : null;

    // Heuristic: pieces still to orient, with some leniency.
    final int oriented = _countOriented(cube);

    if ((20 - oriented + 3) ~/ 4 > depth + 1) return null;

    // All moves (U and D included), most promising first.
    for (final move in _getPhase1MovesAll(cube, lastFace)) {
      if (_skipFace(move ~/ 3, lastFace)) continue;
      final KociembaCube next = cube.clone()..applyMove(move);

      // Allow some worsening of the orientation, but not too much.
      if (_countOriented(next) < oriented - 2) continue;
      final List<String>? result = _idaSearchPhase1(next, depth - 1, [
        ...path,
        KociembaConstants.MOVE_NAMES[move],
      ], move ~/ 3);

      if (result != null) return result;
    }
    return null;
  }

  /// All moves except [lastFace]'s, sorted by how many pieces they orient
  /// (R/L/F/B get a +1 bonus).
  List<int> _getPhase1MovesAll(KociembaCube cube, int lastFace) {
    final List<MapEntry<int, int>> moveScores = [];
    final int currentOriented = _countOriented(cube);

    for (int move = 0; move < KociembaConstants.N_MOVE; move++) {
      final int face = move ~/ 3;

      if (face == lastFace) continue;
      final int gain = _countOriented(cube.clone()..applyMove(move)) - currentOriented;

      moveScores.add(MapEntry(move, face >= 2 ? gain + 1 : gain));
    }
    moveScores.sort((a, b) => b.value.compareTo(a.value));
    return moveScores.map((e) => e.key).toList();
  }

  int _countOriented(KociembaCube cube) {
    int oriented = 0;

    for (int i = 0; i < 12; i++) {
      if (i < 8 && cube.cornerOrient[i] == 0) oriented++;
      if (cube.edgeOrient[i] == 0) oriented++;
    }
    return oriented;
  }

  // PHASE 2: Permute all pieces
  List<String>? _phase2Search(KociembaCube cube) {
    if (cube.isSolved()) return [];
    return _deepen('Phase 2', PHASE2_MAX_DEPTH, (d) => _idaSearchPhase2(cube, d, [], -1));
  }

  List<String>? _idaSearchPhase2(KociembaCube cube, int depth, List<String> path, int lastFace) {
    if (depth == 0) return cube.isSolved() ? path : null;
    if ((_countMisplaced(cube) + 3) ~/ 4 > depth) return null;

    // Only U, D, R2, L2, F2, B2, most promising first.
    for (final move in _getPhase2Moves(cube, KociembaConstants.PHASE2_MOVES, lastFace)) {
      if (_skipFace(move ~/ 3, lastFace)) continue;
      final List<String>? result = _idaSearchPhase2(cube.clone()..applyMove(move), depth - 1, [
        ...path,
        KociembaConstants.MOVE_NAMES[move],
      ], move ~/ 3);

      if (result != null) return result;
    }
    return null;
  }

  /// [moves] except [lastFace]'s, sorted by how many pieces they put in place.
  List<int> _getPhase2Moves(KociembaCube cube, List<int> moves, int lastFace) {
    final List<MapEntry<int, int>> moveScores = [];
    final int currentMisplaced = _countMisplaced(cube);

    for (final move in moves) {
      if (move ~/ 3 == lastFace) continue;
      moveScores.add(
        MapEntry(move, currentMisplaced - _countMisplaced(cube.clone()..applyMove(move))),
      );
    }
    moveScores.sort((a, b) => b.value.compareTo(a.value));
    return moveScores.map((e) => e.key).toList();
  }

  int _countMisplaced(KociembaCube cube) {
    int misplaced = 0;

    for (int i = 0; i < 12; i++) {
      if (i < 8 && cube.cornerPerm[i] != i) misplaced++;
      if (cube.edgePerm[i] != i) misplaced++;
    }
    return misplaced;
  }

  int _moveStringToIndex(String move) {
    final int i = KociembaConstants.MOVE_NAMES.indexOf(move);

    return i < 0 ? 0 : i;
  }
}

/// The main solver function - Synchronous
String solveKociemba(List<List<List<Color>>> faces) {
  try {
    return KociembaSolver().solve(RubiksCube(faces));
  } catch (e) {
    logDebug('solveKociemba error: $e');
    return '';
  }
}
