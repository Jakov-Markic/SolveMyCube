// Move names mirror standard cube notation (R2, UPrime, ...).
// ignore_for_file: constant_identifier_names
import 'package:flutter/material.dart';
import '../core/color_utils.dart';
import '../core/cube_face.dart';

export '../core/cube_face.dart';

/// Every move comes in a group of three: turn, prime, double. [RubiksCube.applyMove]
/// relies on that order (`index % 3`).
// dart format off
enum Move {
  F, FPrime, F2,   f, fPrime, f2,
  R, RPrime, R2,   r, rPrime, r2,
  U, UPrime, U2,   u, uPrime, u2,
  B, BPrime, B2,   b, bPrime, b2,
  L, LPrime, L2,   l, lPrime, l2,
  D, DPrime, D2,   d, dPrime, d2,
  M, MPrime, M2,
  x, xPrime, x2,   y, yPrime, y2,   z, zPrime, z2,
}
// dart format on

typedef _FaceGrid = List<List<Color>>;

/// Whole-cube rotations. Entry `i` says where face `Face.values[i]` comes from
/// after the rotation: the source face and how many clockwise quarter turns it
/// is rotated by.
// dart format off
const Map<Move, List<(Face, int)>> _cubeRotations = {
  //        F               R               U               B               L               D
  Move.x:      [(Face.D, 0), (Face.R, 1), (Face.F, 0), (Face.U, 2), (Face.L, 3), (Face.B, 2)],
  Move.xPrime: [(Face.U, 0), (Face.R, 3), (Face.B, 2), (Face.D, 2), (Face.L, 1), (Face.F, 0)],
  Move.y:      [(Face.R, 0), (Face.B, 0), (Face.U, 1), (Face.L, 0), (Face.F, 0), (Face.D, 3)],
  Move.yPrime: [(Face.L, 0), (Face.F, 0), (Face.U, 3), (Face.R, 0), (Face.B, 0), (Face.D, 1)],
  Move.z:      [(Face.F, 1), (Face.U, 1), (Face.L, 1), (Face.B, 3), (Face.D, 1), (Face.R, 1)],
  Move.zPrime: [(Face.F, 3), (Face.D, 3), (Face.R, 3), (Face.B, 1), (Face.U, 3), (Face.L, 3)],
};
// dart format on

/// Notation token ("R", "R'", "R2", ...) for every [Move].
final Map<String, Move> _tokens = {
  for (final m in Move.values) m.name.replaceFirst('Prime', "'"): m,
};

class RubiksCube {
  /// Sticker colours, indexed `[face][row][column]`.
  List<List<List<Color>>> grid;

  RubiksCube(this.grid);

  RubiksCube clone() => RubiksCube([
    for (final face in grid) [for (final row in face) List.of(row)],
  ]);

  Color getCenterColor(Face face) => grid[face.index][1][1];

  /// Parses standard algorithm notation and applies the moves in order.
  /// Unknown tokens are skipped.
  void executeSequence(String sequence) {
    if (sequence.trim().isEmpty) return;
    for (final token in sequence.split(RegExp(r'\s+'))) {
      final Move? move = _tokens[token];
      if (move != null) applyMove(move);
    }
  }

  /// Applies one move. Every outer turn is a U turn seen from another side
  /// (conjugated by a whole-cube rotation); wide and slice moves are an outer
  /// turn plus a rotation.
  void applyMove(Move move) {
    final Move base = Move.values[move.index - move.index % 3];
    final bool cw = move.index % 3 == 0;

    if (move.index % 3 == 2) {
      applyMove(base);
      applyMove(base);
      return;
    }
    // dart format off
    switch (base) {
    case Move.U: _rotateFace(Face.U, cw ? 1 : 3); _shiftTopRing(cw);
    case Move.D: _rot(Move.x, true); _rot(Move.x, true); _turn(Move.U, cw); _rot(Move.x, true); _rot(Move.x, true);
    case Move.R: _rot(Move.z, false); _turn(Move.U, cw); _rot(Move.z, true);
    case Move.L: _rot(Move.z, true);  _turn(Move.U, cw); _rot(Move.z, false);
    case Move.F: _rot(Move.x, true);  _turn(Move.U, cw); _rot(Move.x, false);
    case Move.B: _rot(Move.x, false); _turn(Move.U, cw); _rot(Move.x, true);
    case Move.u: _turn(Move.D, cw); _rot(Move.y, cw);
    case Move.d: _turn(Move.U, cw); _rot(Move.y, !cw);
    case Move.r: _turn(Move.L, cw); _rot(Move.x, cw);
    case Move.l: _turn(Move.R, cw); _rot(Move.x, !cw);
    case Move.f: _turn(Move.B, cw); _rot(Move.z, cw);
    case Move.b: _turn(Move.F, cw); _rot(Move.z, !cw); // b = F z' (front layer ends unturned)
    case Move.M: _turn(Move.L, !cw); _turn(Move.R, cw); _rot(Move.x, !cw);
    case Move.x || Move.y || Move.z: _rot(base, cw);
    default: throw StateError('unreachable: $base');
    }
    // dart format on
  }

  void rotateCubeX() => _rot(Move.x, true);
  void rotateCubeXPrime() => _rot(Move.x, false);
  void rotateCubeY() => _rot(Move.y, true);
  void rotateCubeYPrime() => _rot(Move.y, false);
  void rotateCubeZ() => _rot(Move.z, true);
  void rotateCubeZPrime() => _rot(Move.z, false);

  /// Applies the clockwise ([cw]) or prime variant of the base move [m].
  void _turn(Move m, bool cw) => applyMove(Move.values[m.index + (cw ? 0 : 1)]);

  /// Rotates the whole cube around [axis] (`Move.x`, `Move.y` or `Move.z`).
  void _rot(Move axis, bool cw) {
    final List<(Face, int)> map = _cubeRotations[Move.values[axis.index + (cw ? 0 : 1)]]!;
    final List<_FaceGrid> old = List.of(grid);

    for (int i = 0; i < 6; i++) {
      grid[i] = _turned(old[map[i].$1.index], map[i].$2);
    }
  }

  /// Rotates [face] in place by [quarters] clockwise quarter turns.
  void _rotateFace(Face face, int quarters) {
    final _FaceGrid t = _turned(grid[face.index], quarters);

    for (int r = 0; r < 3; r++) {
      for (int c = 0; c < 3; c++) {
        grid[face.index][r][c] = t[r][c];
      }
    }
  }

  /// Cycles row 0 of the side faces: F <- R <- B <- L <- F when [cw],
  /// the reverse otherwise.
  void _shiftTopRing(bool cw) {
    final List<int> o = (cw ? [Face.F, Face.R, Face.B, Face.L] : [Face.F, Face.L, Face.B, Face.R])
        .map((f) => f.index)
        .toList();

    for (int i = 0; i < 3; i++) {
      final Color first = grid[o[0]][0][i];

      for (int k = 0; k < 3; k++) {
        grid[o[k]][0][i] = grid[o[k + 1]][0][i];
      }
      grid[o[3]][0][i] = first;
    }
  }

  /// A copy of [m] rotated by [quarters] clockwise quarter turns.
  static _FaceGrid _turned(_FaceGrid m, int quarters) => List.generate(
    3,
    (r) => List.generate(
      3,
      (c) => switch (quarters & 3) {
        0 => m[r][c],
        1 => m[2 - c][r],
        2 => m[2 - r][2 - c],
        _ => m[c][2 - r],
      },
    ),
  );
}

/// True when the edge stickers (f1,r1,c1) and (f2,r2,c2) show
/// [target1] and [target2] in either order.
// dart format off
bool matchEdge(RubiksCube cube, Face f1, int r1, int c1, Face f2, int r2, int c2,
    Color target1, Color target2) {
  // dart format on
  final Color a = cube.grid[f1.index][r1][c1];
  final Color b = cube.grid[f2.index][r2][c2];
  bool eq(Color p, Color q) => ColorUtils.areColorsEqual(p, q);

  return (eq(a, target1) && eq(b, target2)) || (eq(a, target2) && eq(b, target1));
}

/// True when the three corner stickers show [t1], [t2] and [t3] in any order.
// dart format off
bool matchCorner(RubiksCube cube, Face f1, int r1, int c1, Face f2, int r2, int c2,
    Face f3, int r3, int c3, Color t1, Color t2, Color t3) {
  // dart format on
  final List<Color> targets = [t1, t2, t3];
  final List<bool> found = [false, false, false];

  for (final color in [
    cube.grid[f1.index][r1][c1],
    cube.grid[f2.index][r2][c2],
    cube.grid[f3.index][r3][c3],
  ]) {
    // Each sticker claims the first matching target that is still free.
    for (int t = 0; t < 3; t++) {
      if (!found[t] && ColorUtils.areColorsEqual(color, targets[t])) {
        found[t] = true;
        break;
      }
    }
  }
  return found.every((f) => f);
}
