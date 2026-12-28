import 'package:flutter/material.dart';
import '../../core/color_utils.dart';
import 'cfop.dart';

// --- 1. BOTTOM CROSS SOLVER ---
String solveBottomCross(RubiksCube cube) {
  final StringBuffer steps = StringBuffer();

  for (int i = 0; i < 4; i++) {
    final Color cD = cube.getCenterColor(Face.D);
    final Color cF = cube.getCenterColor(Face.F);

    // Unless the DF slot is already solved: bring the (cD, cF) edge to the
    // top layer, turn U until it sits at UF, then drop it into DF.
    if (!ColorUtils.areColorsEqual(cube.grid[Face.D.index][0][1], cD) ||
        !ColorUtils.areColorsEqual(cube.grid[Face.F.index][2][1], cF)) {
      applyStep(cube, steps, _extractCrossEdgeToTop(cube, cD, cF));
      applyStep(cube, steps, _alignCrossEdgeAboveSlot(cube, cD, cF));
      applyStep(cube, steps, _insertCrossEdge(cube, cD));
    }
    applyStep(cube, steps, 'y');
  }

  return steps.toString().trim();
}

/// Brings the target cross edge up to the top layer (U), from wherever it
/// currently is: already on top (nothing to do), parked in a middle-layer
/// slot, or buried in a wrong spot on the bottom (D) layer.
///
/// Returns "" when it's already sitting somewhere in the top layer - in that
/// case `_alignCrossEdgeAboveSlot` handles rotating it into position.
String _extractCrossEdgeToTop(RubiksCube cube, Color cD, Color cF) {
  final bool onTopLayer =
      matchEdge(cube, Face.U, 2, 1, Face.F, 0, 1, cD, cF) ||
      matchEdge(cube, Face.U, 1, 2, Face.R, 0, 1, cD, cF) ||
      matchEdge(cube, Face.U, 0, 1, Face.B, 0, 1, cD, cF) ||
      matchEdge(cube, Face.U, 1, 0, Face.L, 0, 1, cD, cF);
  if (onTopLayer) return "";

  // Middle-layer slots, then wrong bottom-layer slots.
  if (matchEdge(cube, Face.F, 1, 2, Face.R, 1, 0, cD, cF)) return "R U R'";
  if (matchEdge(cube, Face.R, 1, 2, Face.B, 1, 0, cD, cF)) return "R' U R";
  if (matchEdge(cube, Face.B, 1, 2, Face.L, 1, 0, cD, cF)) return "L U L'";
  if (matchEdge(cube, Face.L, 1, 2, Face.F, 1, 0, cD, cF)) return "L' U L";

  if (matchEdge(cube, Face.D, 0, 1, Face.F, 2, 1, cD, cF)) return "F2";
  if (matchEdge(cube, Face.D, 1, 2, Face.R, 2, 1, cD, cF)) return "R2";
  if (matchEdge(cube, Face.D, 2, 1, Face.B, 2, 1, cD, cF)) return "B2";
  if (matchEdge(cube, Face.D, 1, 0, Face.L, 2, 1, cD, cF)) return "L2";

  return "";
}

/// Rotates just the U layer so the target edge - already confirmed to be
/// somewhere in the top layer - sits directly above its DF target slot, at
/// UF. Returns "" if it's already there.
String _alignCrossEdgeAboveSlot(RubiksCube cube, Color cD, Color cF) {
  if (matchEdge(cube, Face.U, 1, 2, Face.R, 0, 1, cD, cF)) return "U"; // UR -> UF
  if (matchEdge(cube, Face.U, 0, 1, Face.B, 0, 1, cD, cF)) return "U2"; // UB -> UF
  if (matchEdge(cube, Face.U, 1, 0, Face.L, 0, 1, cD, cF)) return "U'"; // UL -> UF
  return ""; // already at UF
}

/// Drops the edge sitting at UF (already aligned directly above its DF
/// target slot) into that slot, in whichever of its 2 possible orientations
/// it currently has.
String _insertCrossEdge(RubiksCube cube, Color cD) {
  // Down colour facing up: flip straight down; facing front: re-orient on the way in.
  return ColorUtils.areColorsEqual(cube.grid[Face.U.index][2][1], cD) ? "F2" : "U' R' F R";
}
