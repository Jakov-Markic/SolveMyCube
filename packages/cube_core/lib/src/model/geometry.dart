import 'face.dart';

/// Integer 3D vector. Axes: +x = R, +y = U, +z = F.
typedef Vec3 = (int x, int y, int z);

/// Outward unit normal of each face.
// dart format off
const Map<Face, Vec3> kFaceNormals = {
  Face.F: (0, 0, 1), Face.R: (1, 0, 0), Face.U: (0, 1, 0),
  Face.B: (0, 0, -1), Face.L: (-1, 0, 0), Face.D: (0, -1, 0),
};
// dart format on

/// Geometry of an N×N cube's facelets, in the app's sticker orientation:
/// F/R/B/L are viewed with U on top, U with B on top, D with F on top, and
/// row 0 / col 0 is the top-left of the face as seen from outside.
///
/// Coordinates are doubled so they stay integers: a facelet centre lies on
/// the plane `±size` and its other two coordinates are odd/even steps in
/// `-(size-1) .. size-1`.
class CubeGeometry {
  CubeGeometry._(this.size)
    : positions = List.unmodifiable([
        for (final face in Face.values)
          for (var row = 0; row < size; row++)
            for (var col = 0; col < size; col++) _position(face, row, col, size),
      ]);

  static final Map<int, CubeGeometry> _cache = {};

  /// Shared, cached geometry for a cube of [size] (2 or more).
  factory CubeGeometry.of(int size) {
    if (size < 2) throw ArgumentError.value(size, 'size', 'must be ≥ 2');
    return _cache.putIfAbsent(size, () => CubeGeometry._(size));
  }

  final int size;

  /// Facelet centre for every facelet index (see [CubeGeometry.index]).
  final List<Vec3> positions;

  int get faceletCount => 6 * size * size;

  /// Flat facelet index of `[face][row][col]`.
  int index(Face face, int row, int col) => face.index * size * size + row * size + col;

  /// Face that facelet [i] lies on.
  Face faceOf(int i) => Face.values[i ~/ (size * size)];

  Vec3 normalOf(int i) => kFaceNormals[faceOf(i)]!;

  /// Facelet index at [position], or -1 if none.
  int indexAt(Vec3 position) => _lookup[position] ?? -1;

  late final Map<Vec3, int> _lookup = {for (var i = 0; i < positions.length; i++) positions[i]: i};

  /// Centre of the cubie that facelet [i] belongs to.
  Vec3 cubieOf(int i) {
    final (px, py, pz) = positions[i];
    final (nx, ny, nz) = normalOf(i);
    return (px - nx, py - ny, pz - nz);
  }

  static Vec3 _position(Face face, int row, int col, int n) {
    final a = -(n - 1) + 2 * col; // left → right as seen
    final b = (n - 1) - 2 * row; // top → bottom as seen
    return switch (face) {
      Face.F => (a, b, n),
      Face.B => (-a, b, -n),
      Face.R => (n, b, -a),
      Face.L => (-n, b, a),
      Face.U => (a, n, -b),
      Face.D => (a, -n, b),
    };
  }
}

/// Rotates [v] a quarter turn clockwise as seen looking at the cube from
/// the [axis] side (a unit vector).
Vec3 rotateClockwise(Vec3 v, Vec3 axis) {
  // Rodrigues with θ = -90°: v' = -(a × v) + a (a · v).
  final (x, y, z) = v;
  final (ax, ay, az) = axis;
  final cx = ay * z - az * y;
  final cy = az * x - ax * z;
  final cz = ax * y - ay * x;
  final dot = ax * x + ay * y + az * z;
  return (-cx + ax * dot, -cy + ay * dot, -cz + az * dot);
}

int dot(Vec3 a, Vec3 b) => a.$1 * b.$1 + a.$2 * b.$2 + a.$3 * b.$3;

Vec3 cross(Vec3 a, Vec3 b) =>
    (a.$2 * b.$3 - a.$3 * b.$2, a.$3 * b.$1 - a.$1 * b.$3, a.$1 * b.$2 - a.$2 * b.$1);
