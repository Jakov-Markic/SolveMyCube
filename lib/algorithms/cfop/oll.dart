import 'package:flutter/material.dart';
import '../../core/color_utils.dart';
import 'cfop.dart';

// Hardcoded OLL patterns - these are the 57 known cases
// Format: 21-character string (9 U face + 3 each from F,R,B,L top rows)
final Map<String, String> standardOLLAlgorithms = {
  "000010000010111010111": "R U2 R2 F R F' U2 R' F R F'", // Dot 1
  "000010000011010110111": "F R U R' U' F' f R U R' U' f'", // Dot 2
  "000010001010011011011": "f R U R' U' f' U' F R U R' U' F'", // Dot 3
  "001010000110110010110": "f R U R' U' f' U F R U R' U' F'", // Dot 4
  "110110000011011000001": "l' U2 L U L' U l", // Square 1
  "011011000110100000110": "r U2 R' U' R U' r'", // Square 2
  "010110100011011001000": "r U R' U R U2 r'", // Small Lightning Bolt 1
  "010011001110000100110": "l' U' L U' L' U2 l", // Small Lightning Bolt 2
  "010110001110010100100": "R U R' U' R' F R2 U R' U' F'", // Fish 1
  "001110010001010011001": "R U R' U R' F R F' R U2 R'", // Fish 2
  "011110000011010001001": "r U R' U R' F R F' R U2 r'", // Small Lightning Bolt 3
  "110011000110100100010": "M' R' U' R U' R' U2 R U' R r'", // Small Lightning Bolt 4
  "000111100011001011000": "F U R U' R2 F' R U R U' R'", // Knight Move 1
  "000111001110000110100": "R' F R U R' F' R F U' F'", // Knight Move 2
  "100111000011001010001": "l' U' l L' U' L U l' U l", // Knight Move 3
  "001111000110100010100": "r U r' R U R' U' r U' r'", // Knight Move 4
  "100010001110011010010": "F R' F' R2 r' U R U' R' U' M'", // Dot 5
  "101010000111010010010": "r U R' U R U2 r2 U' R U' R' U2 r", // Dot 6
  "101010000010110010011": "r' R U R U R' U' M' R' F R F'", // Dot 7
  "101010101010010010010": "M U R U R' U' M2 U R U' r'", // Dot 8
  "010111010101000101000": "R U2 R' U' R U R' U' R U' R'", // OCLL 3
  "010111010001000100101": "R U2 R2 U' R2 U' R2 U2 R", // OCLL 4
  "010111111000000101000": "R2 D' R U2 R' D R U2 R", // OCLL 5 (Superman)
  "011111011100000001000": "r U R' U' r' F R F'", // OCLL 6
  "011111110001000000100": "F' r U R' U' r' F R", // OCLL 7
  "011111010100100000100": "R U2 R' U' R U' R'", // OCLL 2 (Anti-Sune)
  "010111110001001001000": "R U R' U R U2 R'", // OCLL 1 (Sune)
  "111110101010010000000": "r U R' U' r' R U R U' R'", // Arrow
  "011110001110010001000": "R U R' U' R U' R' F' U' F R U R'", // Awkward 1
  "010110101010011000100": "F R' F R2 U' R' U' R U R' F2", // Awkward 2
  "011011001110000001010": "R' U' F U R U' R' F' R", // P Shape 1
  "110110100011010100000": "L U F' U' L' U L F L'", // P Shape 2
  "001111001110000011000": "R U R' U' R' F R F'", // T Shape 1
  "000111101010001010100": "R U R2 U' R' F R U R U' F'", // C Shape 1
  "100011011100001010010": "R U2 R2 F R F' R U2 R'", // Fish 3
  "110011001010000100011": "L' U' L U' L' U L U L F' L' F", // W Shape 1
  "110110001110011000000": "F R' F' R U R U' R'", // Fish 4
  "011110100010110001000": "R U R' U R U' R' U' R' F R F'", // W Shape 2
  "001111100010100011000": "L F' L' U' L U F U' L'", // Big Lightning Bolt 1
  "100111001010000110001": "R' F R U R' U' F' U R", // Big Lightning Bolt 2
  "010110101010010101000": "R U R' U R U2 R' F R U R' U' F'", // Awkward 3
  "101110010101010010000": "R' U' R U' R' U2 R F R U R' U' F'", // Awkward 4
  "011011001010000000111": "F' U' L' U L F", // P Shape 3
  "110110100010111000000": "F U R U' R' F'", // P Shape 4
  "001111001010000010101": "F R U R' U' F'", // T Shape 2
  "110010110000111000010": "R' U' R' F R F' U R", // C Shape 2
  "010011000110101001010": "R' U' R' F R F' R' F R F' U R", // L Shape 1
  "010110000011010100101": "F R U R' U' R U R' U' F'", // L Shape 2
  "010011000011000100111": "r U' r2 U r2 U r2 U' r", // L Shape 3
  "000011010001000110111": "r' U r2 U' r2 U' r2 U r'", // L Shape 4
  "000111000110101011000": "F U R U' R' U R U' R' F'", // I Shape 1
  "010010010100111001010": "R U R' U R U' B U' B' R'", // I Shape 2
  "010011000111000101010": "l' U2 L U L' U' L U L' U l", // L Shape 5
  "010110000111010101000": "r U2 R' U' R U R' U' R U' r'", // L Shape 6
  "000111000111000111000": "R' F R U R U' R2 F' R2 U' R' U R U R'", // I Shape 3
  "000111000010101010101": "r' U' r U' R' U R U' R' U R r' U r", // I Shape 4
  "101111101010000010000": "R U R' U' M' U R U' r'", // H Shape
};

/// OLL signature: the 9 U stickers row by row, then the top rows of F, R, B
/// and L; '1' where a sticker shows [centers] U colour. [centers] holds the
/// U, F, R, B, L centre colours and each face is looked up by its centre, so
/// the signature follows the cube's current orientation.
String _getOrientedOLLSignature(RubiksCube cube, List<Color> centers) {
  final List<int> faces = [for (final c in centers) _findFaceByCenter(cube, c)];
  final StringBuffer sig = StringBuffer();

  for (int k = 0; k < faces.length; k++) {
    for (int r = 0; r < (k == 0 ? 3 : 1); r++) {
      for (int c = 0; c < 3; c++) {
        sig.write(ColorUtils.areColorsEqual(cube.grid[faces[k]][r][c], centers[0]) ? "1" : "0");
      }
    }
  }
  return sig.toString();
}

int _findFaceByCenter(RubiksCube cube, Color centerColor) {
  for (int i = 0; i < 6; i++) {
    if (ColorUtils.areColorsEqual(cube.grid[i][1][1], centerColor)) return i;
  }
  throw StateError("Could not find face with center color");
}

/// Orients the last layer. Returns the moves applied to [cube].
///
/// Tries the 4 U-turn setups (AUF). The signature is read relative to the
/// face centres, so a whole-cube `y` rotation can never reveal a case that
/// the 4 U setups miss; an earlier y-rotation search was dead code and also
/// applied its U setup twice while recording it once (roadmap P0-1).
/// Throws [StateError] when no standard OLL case matches (invalid cube).
String solveOLL(RubiksCube cube) {
  if (cube.checkOLL()) return "";

  final List<Color> centers = [
    for (final f in [Face.U, Face.F, Face.R, Face.B, Face.L]) cube.getCenterColor(f),
  ];

  for (int uRot = 0; uRot < 4; uRot++) {
    final String? algorithm = standardOLLAlgorithms[_getOrientedOLLSignature(cube, centers)];

    if (algorithm != null) {
      // The cube already carries the uRot setup turns from earlier iterations.
      cube.executeSequence(algorithm);
      return "${"U " * uRot}$algorithm".trim();
    }
    cube.executeSequence("U");
  }
  // Four U turns bring the cube back to where it started.
  throw StateError(
    "OLL case not found in 57 standard cases. Signature: ${_getOrientedOLLSignature(cube, centers)}",
  );
}
