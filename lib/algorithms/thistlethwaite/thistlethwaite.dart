import '../../core/log.dart';
import 'package:flutter/material.dart';
import '../rubik_cube.dart';

export 'thistlethwaite.dart' show solveThistlethwaite;

/// Thistlethwaite's algorithm, 4 phases. WIP: the phase goal checks are
/// still stubs that always pass.
class ThistlethwaiteSolver {
  static const int maxDepth = 7; // each phase is small

  static const List<String> _phaseNames = [
    'Phase 1: Orienting edges...', // orient all edges
    'Phase 2: Orienting corners...', // orient corners, place U/D edges
    'Phase 3: Placing edges...', // place all edges
    'Phase 4: Solving corners...', // solve corners (last phase)
  ];

  /// Move indices each phase may use (indices into [Move.values]).
  // dart format off
  static const List<List<int>> _phaseMoves = [
    [4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17],
    [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17],
    [0, 1, 2, 4, 6, 7, 8, 10, 12, 13, 14, 16], // U, D, R2, L2, F2, B2
    [1, 4, 7, 10, 13, 16],                    // U2, D2, R2, L2, F2, B2
  ];
  // dart format on

  String solve(RubiksCube cube) {
    try {
      final List<String> solution = [];

      logDebug("Starting Thistlethwaite Solver...");
      for (int phase = 0; phase < 4; phase++) {
        logDebug(_phaseNames[phase]);
        final List<String>? moves = _solvePhase(cube, phase);

        if (moves == null) return '';
        if (phase < 3) {
          for (final move in moves) {
            cube.executeSequence(move);
          }
        }
        solution.addAll(moves);
      }
      logDebug("Solution found: ${solution.length} moves");
      return solution.join(' ');
    } catch (e) {
      logDebug('Error: $e');
      return '';
    }
  }

  /// Iterative deepening up to [maxDepth] for one phase.
  List<String>? _solvePhase(RubiksCube cube, int phase) {
    for (int depth = 1; depth <= maxDepth; depth++) {
      final List<String>? result = _search(cube, phase, depth, [], -1);

      if (result != null) return result;
    }
    return null;
  }

  List<String>? _search(RubiksCube cube, int phase, int depth, List<String> path, int lastFace) {
    if (depth == 0) return _isPhaseComplete(cube, phase) ? path : null;

    for (final move in _phaseMoves[phase]) {
      final int face = move ~/ 3;

      if (face == lastFace) continue;
      final RubiksCube next = cube.clone()..applyMove(Move.values[move]);
      final List<String>? result = _search(next, phase, depth - 1, [
        ...path,
        KociembaConstants.moveNames[move],
      ], face);

      if (result != null) return result;
    }
    return null;
  }

  /// Phase goals: edges oriented, corners oriented, edges placed, solved.
  /// TODO: implement; every check passes for now.
  bool _isPhaseComplete(RubiksCube cube, int phase) => true;
}

/// Move names for the solver output.
class KociembaConstants {
  // dart format off
  static const List<String> moveNames = [
    'U', 'U2', "U'",  'D', 'D2', "D'",  'R', 'R2', "R'",
    'L', 'L2', "L'",  'F', 'F2', "F'",  'B', 'B2', "B'",
  ];
  // dart format on
}

String solveThistlethwaite(List<List<List<Color>>> faces) {
  try {
    return ThistlethwaiteSolver().solve(RubiksCube(faces));
  } catch (e) {
    logDebug('Thistlethwaite error: $e');
    return '';
  }
}
