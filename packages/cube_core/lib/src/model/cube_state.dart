import 'dart:math' as math;

import '../moves/move.dart';
import 'face.dart';
import 'geometry.dart';

/// Immutable sticker state of an N×N cube.
///
/// Each facelet holds the [Face] whose colour it shows. Facelets are stored
/// flat in app order `[F, R, U, B, L, D][row][col]` with the orientation
/// documented on [CubeGeometry]. Colours belong to the UI: map them to
/// faces before building a state.
class CubeState {
  CubeState._(this.size, List<Face> facelets) : facelets = List.unmodifiable(facelets);

  /// A solved cube of [size] (3 by default).
  factory CubeState.solved([int size = 3]) {
    CubeGeometry.of(size); // validates size
    return CubeState._(size, [
      for (final face in Face.values)
        for (var i = 0; i < size * size; i++) face,
    ]);
  }

  /// Builds a state from a flat list in app order.
  factory CubeState.fromFacelets(List<Face> facelets) {
    final size = _sizeFor(facelets.length);
    return CubeState._(size, facelets);
  }

  /// Builds a state from a `[face][row][col]` grid in app order.
  factory CubeState.fromGrid(List<List<List<Face>>> grid) {
    if (grid.length != 6) {
      throw ArgumentError('Expected 6 faces, got ${grid.length}');
    }
    final size = grid.first.length;
    for (final face in grid) {
      if (face.length != size || face.any((row) => row.length != size)) {
        throw ArgumentError('Every face must be $size×$size');
      }
    }
    return CubeState._(size, [
      for (final face in grid)
        for (final row in face) ...row,
    ]);
  }

  /// Parses a facelet string in standard `URFDLB` order (54 characters for
  /// 3×3), as used by Kociemba-style solvers. Each face is read row by row
  /// in the same orientation the app uses, so no stickers are rotated.
  factory CubeState.fromFaceletString(String facelets) {
    final size = _sizeFor(facelets.length);
    final perFace = size * size;
    final byFace = <Face, List<Face>>{};
    for (var k = 0; k < 6; k++) {
      byFace[kFaceletStringOrder[k]] = [
        for (var i = 0; i < perFace; i++) Face.fromLetter(facelets[k * perFace + i]),
      ];
    }
    return CubeState._(size, [for (final face in Face.values) ...byFace[face]!]);
  }

  final int size;

  /// Flat facelets in app order. Unmodifiable.
  final List<Face> facelets;

  Face at(Face face, int row, int col) => facelets[CubeGeometry.of(size).index(face, row, col)];

  /// The `[face][row][col]` grid in app order (a fresh, mutable copy).
  List<List<List<Face>>> toGrid() => [
    for (final face in Face.values)
      [
        for (var row = 0; row < size; row++)
          [for (var col = 0; col < size; col++) at(face, row, col)],
      ],
  ];

  /// The standard `URFDLB` facelet string (see [CubeState.fromFaceletString]).
  String toFaceletString() {
    final buffer = StringBuffer();
    for (final face in kFaceletStringOrder) {
      for (var row = 0; row < size; row++) {
        for (var col = 0; col < size; col++) {
          buffer.write(at(face, row, col).name);
        }
      }
    }
    return buffer.toString();
  }

  /// True when every face shows a single colour (any whole-cube
  /// orientation counts as solved).
  bool get isSolved {
    final perFace = size * size;
    for (var f = 0; f < 6; f++) {
      final first = facelets[f * perFace];
      for (var i = 1; i < perFace; i++) {
        if (facelets[f * perFace + i] != first) return false;
      }
    }
    return true;
  }

  CubeState apply(Move move) {
    final perm = move.permutation(size);
    return CubeState._(size, [for (final source in perm) facelets[source]]);
  }

  /// Applies a space-separated algorithm such as `"R U R' U'"`.
  CubeState applyAlgorithm(String algorithm) =>
      parseAlgorithm(algorithm).fold(this, (state, move) => state.apply(move));

  @override
  bool operator ==(Object other) =>
      other is CubeState && other.size == size && _listEquals(other.facelets, facelets);

  @override
  int get hashCode => Object.hash(size, Object.hashAll(facelets));

  @override
  String toString() => 'CubeState(${size}x$size, ${toFaceletString()})';

  static int _sizeFor(int length) {
    final size = math.sqrt(length / 6).round();
    if (size < 2 || 6 * size * size != length) {
      throw FormatException('$length facelets is not a valid cube');
    }
    return size;
  }

  static bool _listEquals(List<Face> a, List<Face> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
}
