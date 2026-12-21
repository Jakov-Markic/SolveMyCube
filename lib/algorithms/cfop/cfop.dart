import 'package:cube_core/cube_core.dart' show simplifyAlgorithm;
import 'package:flutter/material.dart';
import 'bottom_cross.dart';
import 'f2l.dart';
import 'oll.dart';
import 'pll.dart';
import '../rubik_cube.dart';

export '../rubik_cube.dart';

extension CfopRubiksCubeExtension on RubiksCube {
  bool checkBottomCross() {
    final Color d = getCenterColor(Face.D);
    final List<List<Color>> down = grid[Face.D.index];

    if (down[0][1] != d || down[1][2] != d || down[2][1] != d || down[1][0] != d) return false;
    for (final face in [Face.F, Face.R, Face.B, Face.L]) {
      if (grid[face.index][2][1] != getCenterColor(face)) return false;
    }
    return true;
  }

  /// The bottom two rows of every side face match their centre.
  bool checkF2L() => [Face.F, Face.R, Face.B, Face.L].every((f) => _rowsSolved(f, 1));

  bool checkOLL() => _rowsSolved(Face.U, 0);

  bool checkPLL() => Face.values.every((f) => _rowsSolved(f, 0));

  /// True when rows [fromRow]..2 of [face] all have the centre colour.
  bool _rowsSolved(Face face, int fromRow) {
    final Color center = getCenterColor(face);

    for (int r = fromRow; r < 3; r++) {
      for (int c = 0; c < 3; c++) {
        if (grid[face.index][r][c] != center) return false;
      }
    }
    return true;
  }
}

// --- CFOP SOLVER ENGINE ---

String solveCfop(List<List<List<Color>>> cubeFaces) {
  final RubiksCube cube = RubiksCube(cubeFaces);
  final StringBuffer out = StringBuffer();

  // Cross, F2L, OLL, PLL: run each stage that is not already done.
  if (!cube.checkBottomCross()) out.write('${solveBottomCross(cube)} ');
  if (!cube.checkF2L()) out.write('${solveF2L(cube)} ');
  if (!cube.checkOLL()) out.write('${solveOLL(cube)} ');
  if (!cube.checkPLL()) out.write(solvePLL(cube));

  return optimizeAlgorithm(out.toString());
}

/// Applies [alg] to [cube] and records it in [steps]. An empty [alg] does nothing.
void applyStep(RubiksCube cube, StringBuffer steps, String alg) {
  if (alg.isEmpty) return;
  cube.executeSequence(alg);
  steps.write('$alg ');
}

/// Optimizes and minimizes a Rubik's Cube move sequence string.
/// Combines redundant turns (e.g., U U U -> U') and cancels out opposing
/// turns (e.g., U U' -> empty). Delegates to `cube_core`.
String optimizeAlgorithm(String rawAlgorithm) => simplifyAlgorithm(rawAlgorithm);
