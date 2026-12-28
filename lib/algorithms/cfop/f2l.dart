import 'package:flutter/material.dart';
import 'cfop.dart';
import '../../core/color_utils.dart';

//-- 2. FIRST TWO LAYERS (F2L) SOLVER ---

String solveF2L(RubiksCube cube) {
  final StringBuffer steps = StringBuffer();

  // Step A: the 4 bottom corners. Kick the target corner out of a wrong bottom
  // slot, turn U until it sits above DFR, drop it in, then look at the next slot.
  for (int i = 0; i < 4; i++) {
    final Color cD = cube.getCenterColor(Face.D);
    final Color cF = cube.getCenterColor(Face.F);
    final Color cR = cube.getCenterColor(Face.R);

    applyStep(cube, steps, _extractCornerFromBottomSlot(cube, cD, cF, cR));
    applyStep(cube, steps, _alignCornerAboveSlot(cube, cD, cF, cR));
    applyStep(cube, steps, _insertCornerIntoSlot(cube, cD, cF, cR));
    applyStep(cube, steps, 'y');
  }

  // Step B: the 4 middle-layer edges, each into FR.
  for (int i = 0; i < 4; i++) {
    final Color cF = cube.getCenterColor(Face.F);
    final Color cR = cube.getCenterColor(Face.R);

    if (!_stickersAre(cube, [(Face.F, 1, 2, cF), (Face.R, 1, 0, cR)])) {
      applyStep(cube, steps, _extractEdgeFromMiddleSlot(cube, cF, cR));
      applyStep(cube, steps, _insertEdgeFromTop(cube, cF, cR));
    }
    applyStep(cube, steps, 'y');
  }

  return steps.toString().trim();
}

/// True when every (face, row, col, colour) sticker has that colour.
bool _stickersAre(RubiksCube cube, List<(Face, int, int, Color)> stickers) {
  for (final (face, r, c, color) in stickers) {
    if (!ColorUtils.areColorsEqual(cube.grid[face.index][r][c], color)) return false;
  }
  return true;
}

/// True when the DFR corner is solved and correctly twisted.
bool _dfrSolved(RubiksCube cube, Color cD, Color cF, Color cR) =>
    _stickersAre(cube, [(Face.D, 0, 2, cD), (Face.F, 2, 2, cF), (Face.R, 2, 0, cR)]);

/// Pops the target corner out of a *wrong* bottom-layer slot (DFR/DBR/DBL/DFL)
/// and up into the top layer, using the slot-specific "sexy move" commutator
/// for that corner (each one is a self-inverse-ish R/U or B/U or L/U pattern,
/// so it never disturbs anything outside the R/B/L face it turns).
///
/// Returns "" when there's nothing to extract - either the corner is already
/// correctly placed in DFR, or it's not stuck in a bottom slot at all (it's
/// somewhere in the top layer already, which `_alignCornerAboveSlot` handles).
String _extractCornerFromBottomSlot(RubiksCube cube, Color cD, Color cF, Color cR) {
  // Right colours in DFR: solved, or parked with the wrong twist.
  if (matchCorner(cube, Face.D, 0, 2, Face.F, 2, 2, Face.R, 2, 0, cD, cF, cR)) {
    return _dfrSolved(cube, cD, cF, cR) ? "" : "R U R' U'";
  }
  // DBR, DBL, DFL.
  if (matchCorner(cube, Face.D, 2, 2, Face.R, 2, 2, Face.B, 2, 0, cD, cF, cR)) return "R' U R";
  if (matchCorner(cube, Face.D, 2, 0, Face.B, 2, 2, Face.L, 2, 0, cD, cF, cR)) return "B' U B";
  if (matchCorner(cube, Face.D, 0, 0, Face.L, 2, 2, Face.F, 2, 0, cD, cF, cR)) return "L' U L";
  return "";
}

/// Rotates just the U layer so the target corner - already confirmed to be
/// somewhere in the top layer - sits directly above its DFR target slot, at
/// UFR. Returns "" if it's already there.
String _alignCornerAboveSlot(RubiksCube cube, Color cD, Color cF, Color cR) {
  if (matchCorner(cube, Face.U, 0, 2, Face.R, 0, 2, Face.B, 0, 0, cD, cF, cR)) return "U"; // UBR
  if (matchCorner(cube, Face.U, 0, 0, Face.B, 0, 2, Face.L, 0, 0, cD, cF, cR)) return "U2"; // UBL
  if (matchCorner(cube, Face.U, 2, 0, Face.L, 0, 2, Face.F, 0, 0, cD, cF, cR)) return "U'"; // UFL
  return ""; // already at UFR
}

/// Inserts the corner sitting at UFR (already aligned directly above its
/// DFR target slot) into that slot.
///
/// A corner aligned above its slot only has 3 possible twists, and each one
/// has its own short, fixed R/U-only algorithm that solves it in a single
/// shot - which one to run is looked up directly from which face carries the
/// down-color (D-center) sticker. This replaces retrying the plain "sexy
/// move" (R U R' U') in a loop until the colors happened to line up, which
/// could take anywhere from 1 to 6 repeats and had no real guarantee of
/// terminating beyond an emergency abort after 6 tries.
///
/// All 3 algorithms only turn R and U, so - same as the extraction step -
/// they never disturb corners already solved on the B/L faces.
String _insertCornerIntoSlot(RubiksCube cube, Color cD, Color cF, Color cR) {
  if (_dfrSolved(cube, cD, cF, cR)) return ""; // came in pre-aligned and twisted right
  if (_stickersAre(cube, [(Face.U, 2, 2, cD)])) return "R2 U R2 U' R2"; // down colour faces up
  if (_stickersAre(cube, [(Face.F, 0, 2, cD)])) return "U R U' R'"; // ... faces the front
  return "R U R'"; // ... faces the right
}

/// Pops the target edge out of a *wrong* middle-layer slot (FR/BR/BL/FL) and
/// up into the top layer. Returns "" if it isn't stuck in a middle slot (it's
/// either already solved, or already sitting in the top layer waiting for
/// `_insertEdgeFromTop`). BR/BL/FL use the FR pattern rotated 1/2/3 slots.
String _extractEdgeFromMiddleSlot(RubiksCube cube, Color cF, Color cR) {
  if (matchEdge(cube, Face.F, 1, 2, Face.R, 1, 0, cF, cR)) return "R U R' U' F' U' F"; // FR
  if (matchEdge(cube, Face.R, 1, 2, Face.B, 1, 0, cF, cR)) return "B U B' U' R' U' R"; // BR
  if (matchEdge(cube, Face.B, 1, 2, Face.L, 1, 0, cF, cR)) return "L U L' U' B' U' B"; // BL
  if (matchEdge(cube, Face.L, 1, 2, Face.F, 1, 0, cF, cR)) return "F U F' U' L' U' L"; // FL
  return "";
}

/// The 8 top-layer edge cases (4 positions x 2 orientations): the side face
/// whose top-middle sticker is checked, the U sticker next to it, whether the
/// side sticker shows the F colour (else the R colour), and the algorithm.
// dart format off
const List<(Face, int, int, bool, String)> _edgeInserts = [
  (Face.F, 2, 1, true,  "U R U' R' U' F' U F"),   // UF, F colour on F
  (Face.R, 1, 2, true,  "U2 R U' R' U' F' U F"),  // UR, F colour on R
  (Face.B, 0, 1, true,  "U' R U' R' U' F' U F"),  // UB, F colour on B
  (Face.L, 1, 0, true,  "R U' R' U' F' U F"),     // UL, F colour on L
  (Face.R, 1, 2, false, "U' F' U F U R U' R'"),   // UR, F colour on U
  (Face.B, 0, 1, false, "F' U F U R U' R'"),      // UB, F colour on U
  (Face.L, 1, 0, false, "U F' U F U R U' R'"),    // UL, F colour on U
  (Face.F, 2, 1, false, "U2 F' U F U R U' R'"),   // UF, F colour on U
];
// dart format on

/// Inserts the target edge - now somewhere in the top layer - into the FR
/// slot, picking the case from [_edgeInserts] that matches where it sits.
String _insertEdgeFromTop(RubiksCube cube, Color cF, Color cR) {
  for (final (side, ur, uc, sideIsF, alg) in _edgeInserts) {
    final (Color s, Color u) = sideIsF ? (cF, cR) : (cR, cF);

    if (_stickersAre(cube, [(side, 0, 1, s), (Face.U, ur, uc, u)])) return alg;
  }
  return "";
}
