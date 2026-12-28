import 'package:cube_core/cube_core.dart';

/// Corner slots in Kociemba order: URF, UFL, ULB, UBR, DFR, DLF, DBL, DRB.
const int cornerCount = 8;

/// Edge slots in Kociemba order: UR, UF, UL, UB, DR, DF, DL, DB, FR, FL,
/// BL, BR. Slots 8–11 are the E (middle) slice.
const int edgeCount = 12;

// Facelet indices in the URFDLB facelet string (U1 = 0 ... B9 = 53),
// listed clockwise around each piece starting from its U or D sticker.
const List<List<int>> _cornerFacelets = [
  [8, 9, 20],
  [6, 18, 38],
  [0, 36, 47],
  [2, 45, 11],
  [29, 26, 15],
  [27, 44, 24],
  [33, 53, 42],
  [35, 17, 51],
];
const List<List<int>> _edgeFacelets = [
  [5, 10],
  [7, 19],
  [3, 37],
  [1, 46],
  [32, 16],
  [28, 25],
  [30, 43],
  [34, 52],
  [23, 12],
  [21, 41],
  [50, 39],
  [48, 14],
];

/// The 18 face turns in search order: `U U2 U' R R2 R' F ... B'`.
/// Index `3 * face + (turns - 1)` with faces in URFDLB order.
final List<String> faceTurnTokens = [
  for (final face in kFaceletStringOrder)
    for (final suffix in const ['', '2', "'"]) '${face.name}$suffix',
];

/// Pure Dart (no Flutter imports) so it can run in any isolate and in
/// command-line tools.
///
/// A 3×3 cube as pieces: which piece sits in each slot and how it is
/// twisted or flipped. Mutable; used only inside the search solvers.
class CubieCube {
  CubieCube(this.cp, this.co, this.ep, this.eo);

  /// The solved cube.
  CubieCube.solved()
    : cp = List.generate(cornerCount, (i) => i),
      co = List.filled(cornerCount, 0),
      ep = List.generate(edgeCount, (i) => i),
      eo = List.filled(edgeCount, 0);

  /// Reads a 3×3 [CubeState]. Colours are taken relative to the centres, so
  /// any whole-cube orientation works. Throws [ArgumentError] when a
  /// sticker combination is not a real piece; it does not check twist,
  /// flip or parity (use `CubeValidator` for that).
  factory CubieCube.fromCubeState(CubeState state) {
    if (state.size != 3) {
      throw ArgumentError('Only 3×3 cubes can be solved');
    }
    final facelets = state.toFaceletString();
    // Colour of each centre → the face letter of that position.
    final homeOf = <String, int>{};
    for (var f = 0; f < 6; f++) {
      homeOf[facelets[f * 9 + 4]] = f;
    }
    if (homeOf.length != 6) throw ArgumentError('Two centres match');
    final f = [
      for (final c in facelets.split('')) homeOf[c] ?? (throw ArgumentError('Unknown colour $c')),
    ];
    // Face indices in URFDLB order: U0 R1 F2 D3 L4 B5.
    const cornerFaces = [
      [0, 1, 2], [0, 2, 4], [0, 4, 5], [0, 5, 1], //
      [3, 2, 1], [3, 4, 2], [3, 5, 4], [3, 1, 5],
    ];
    const edgeFaces = [
      [0, 1], [0, 2], [0, 4], [0, 5], [3, 1], [3, 2], //
      [3, 4], [3, 5], [2, 1], [2, 4], [5, 4], [5, 1],
    ];
    final cube = CubieCube.solved();
    for (var slot = 0; slot < cornerCount; slot++) {
      final stickers = [for (final i in _cornerFacelets[slot]) f[i]];
      final ori = stickers.indexWhere((s) => s == 0 || s == 3);
      if (ori < 0) throw ArgumentError('Corner $slot has no U/D sticker');
      final c1 = stickers[(ori + 1) % 3];
      final c2 = stickers[(ori + 2) % 3];
      final piece = cornerFaces.indexWhere(
        (p) => p[0] == stickers[ori] && p[1] == c1 && p[2] == c2,
      );
      if (piece < 0) throw ArgumentError('Corner $slot is not a real piece');
      cube.cp[slot] = piece;
      cube.co[slot] = ori;
    }
    for (var slot = 0; slot < edgeCount; slot++) {
      final a = f[_edgeFacelets[slot][0]];
      final b = f[_edgeFacelets[slot][1]];
      var piece = edgeFaces.indexWhere((p) => p[0] == a && p[1] == b);
      var ori = 0;
      if (piece < 0) {
        piece = edgeFaces.indexWhere((p) => p[0] == b && p[1] == a);
        ori = 1;
      }
      if (piece < 0) throw ArgumentError('Edge $slot is not a real piece');
      cube.ep[slot] = piece;
      cube.eo[slot] = ori;
    }
    return cube;
  }

  final List<int> cp;
  final List<int> co;
  final List<int> ep;
  final List<int> eo;

  CubieCube copy() => CubieCube(cp.toList(), co.toList(), ep.toList(), eo.toList());

  /// This cube followed by [move] (Kociemba's `cube * move`).
  CubieCube multiply(CubieCube move) {
    return CubieCube(
      [for (var i = 0; i < cornerCount; i++) cp[move.cp[i]]],
      [for (var i = 0; i < cornerCount; i++) (co[move.cp[i]] + move.co[i]) % 3],
      [for (var i = 0; i < edgeCount; i++) ep[move.ep[i]]],
      [for (var i = 0; i < edgeCount; i++) (eo[move.ep[i]] + move.eo[i]) % 2],
    );
  }

  /// Applies face turn [m] (an index into [faceTurnTokens]).
  CubieCube turn(int m) => multiply(faceTurns[m]);

  bool get isSolved {
    for (var i = 0; i < cornerCount; i++) {
      if (cp[i] != i || co[i] != 0) return false;
    }
    for (var i = 0; i < edgeCount; i++) {
      if (ep[i] != i || eo[i] != 0) return false;
    }
    return true;
  }

  /// The 18 face turns as cubie cubes, derived from the app's own move
  /// engine so notation always matches what the UI animates.
  static final List<CubieCube> faceTurns = [
    for (final token in faceTurnTokens)
      CubieCube.fromCubeState(CubeState.solved().apply(Move.parse(token))),
  ];
}
