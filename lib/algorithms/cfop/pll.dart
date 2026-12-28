import 'package:flutter/material.dart';
import 'cfop.dart';
import '../../core/color_utils.dart';

final Map<String, String> standardPLLAlgorithms = {
  // --- A Permutations ---
  "002310121233": "R' F R' B2 R F' R' B2 R2", // Aa Perm
  "001212320133": "R2 B2 R F R' B2 R F' R", // Ab Perm
  // --- E Permutation ---
  "103012321230": "R' U L' D2 L U' R L' U R' D2 R U' L", // E Perm
  // --- F Permutation ---
  "021210102333": "R' U' F' R U R' U' R' F R2 U' R' U' R U R' U R", // F Perm
  // --- G Permutations ---
  "011230102323": "R2 U R' U R' U' R U' R2 U' D R' U R D'", // Ga Perm
  "021200132313": "R' U' R U D' R2 U R' U R U' R U' R2 D", // Gb Perm
  "021230112303": "R2 U' R U' R U R' U R2 U D' R U' R' D", // Gc Perm
  "031220102313": "R U R' U' D R2 U' R U' R' U R' U R2 D'", // Gd Perm
  // --- H Permutation ---
  "020131202313": "M2 U M2 U2 M2 U M2", // H Perm
  // --- J Permutations ---
  "001220112333": "R' U2 R U R' U2 L U' R U L'", // Ja Perm
  "011200122333": "R U R' F' R U R' U' R' F R2 U' R' U'", // Jb Perm
  // --- N Permutations ---
  "200133022311": "R U R' U R U R' F' R U R' U' R' F R2 U' R' U2 R U' R'", // Na Perm
  "113002331220": "R' U L' U2 R U' L R' U L' U2 R U' L", // Nb Perm
  // --- R Permutations ---
  "330103021212": "R U R' F' R U2 R' U2 R' F R U R U2 R'", // Ra Perm
  "010102321233": "R' U2 R U2 R' F R U R' U' R' F' R2 U'", // Rb Perm
  // --- T Permutation ---
  "001230122313": "R U R' U' R' F R2 U' R' U' R U R' F'", // T Perm
  // --- U Permutations ---
  "010131222303": "R U' R U R U R U' R' U' R2", // Ua Perm
  "030101222313": "R2 U R U R' U' R' U' R' U R'", // Ub Perm
  // --- V Permutation ---
  "002321210133": "R' U R' U' B' R' B2 U' B' U B' R B R", // V Perm
  // --- Y Permutation ---
  // (previously stored under the non-standard label "W" with a broken
  // algorithm that didn't preserve F2L; the 21-name PLL set uses Y here)
  "002311230123": "F R U' R' U' R U R' F' R U R' U' R' F R F'", // Y Perm
  // --- Z Permutation ---
  "010101232323": "M2 U M2 U M' U2 M2 U2 M' U2", // Z Perm
};

/// Permutes the last layer: tries the 4 U setups under each of the 4 `y`
/// angles until the top-row signature is solved or a known case, then turns U
/// until the front edge lines up (AUF).
String solvePLL(RubiksCube cube) {
  final StringBuffer steps = StringBuffer();

  for (int i = 0; i < 16; i++) {
    final String signature = _getPLLSignature(cube);
    final String? algorithm = signature == "000111222333" ? "" : standardPLLAlgorithms[signature];

    if (algorithm != null) {
      applyStep(cube, steps, algorithm);
      for (int auf = 0; !_frontEdgeAligned(cube);) {
        applyStep(cube, steps, 'U');
        if (++auf >= 4) throw StateError("Final AUF alignment failed.");
      }
      return steps.toString().trim().replaceAll(RegExp(r'\s+'), ' ');
    }
    applyStep(cube, steps, 'U');
    if (i % 4 == 3) applyStep(cube, steps, 'y'); // next whole-cube angle
  }

  throw StateError("Cube is in an invalid PLL state or signature is missing from database.");
}

bool _frontEdgeAligned(RubiksCube cube) =>
    ColorUtils.areColorsEqual(cube.grid[Face.F.index][0][1], cube.getCenterColor(Face.F));

/// Top rows of F, R, B, L (clockwise), each sticker coded by which side
/// centre it matches: 0 F, 1 R, 2 B, 3 L, ? none.
String _getPLLSignature(RubiksCube cube) {
  final List<Face> sides = [Face.F, Face.R, Face.B, Face.L];
  final List<Color> centers = [for (final f in sides) cube.getCenterColor(f)];
  final StringBuffer sig = StringBuffer();

  for (final face in sides) {
    for (int c = 0; c < 3; c++) {
      final int code = centers.indexWhere(
        (center) => ColorUtils.areColorsEqual(cube.grid[face.index][0][c], center),
      );
      sig.write(code < 0 ? '?' : '$code');
    }
  }
  return sig.toString();
}
