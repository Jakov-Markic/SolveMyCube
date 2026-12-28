import '../model/face.dart';
import '../model/geometry.dart';
import '../puzzles/puzzle_kind.dart';
import 'puzzle_geometry.dart';
import 'vec3d.dart';

/// In-plane axes of each face as seen from outside (`u` = right, `v` = up),
/// matching the app's sticker orientation in `CubeGeometry`.
const Map<Face, (Vec3d, Vec3d)> kFaceAxes = {
  Face.F: (Vec3d(1, 0, 0), Vec3d(0, 1, 0)),
  Face.B: (Vec3d(-1, 0, 0), Vec3d(0, 1, 0)),
  Face.R: (Vec3d(0, 0, -1), Vec3d(0, 1, 0)),
  Face.L: (Vec3d(0, 0, 1), Vec3d(0, 1, 0)),
  Face.U: (Vec3d(1, 0, 0), Vec3d(0, 0, -1)),
  Face.D: (Vec3d(1, 0, 0), Vec3d(0, 0, 1)),
};

Vec3d faceNormal(Face face) {
  final (x, y, z) = kFaceNormals[face]!;
  return Vec3d(x.toDouble(), y.toDouble(), z.toDouble());
}

/// Gap between stickers as a share of the cell (design: 7.5 % up to 3×3,
/// 9 % up to 6×6, 11 % above).
double stickerGap(int n) => n <= 3
    ? 0.075
    : n <= 6
    ? 0.09
    : 0.11;

/// Builds the render mesh of an N×N cube spanning `[-1, 1]³`.
PuzzleGeometry buildCubeMesh(PuzzleKind kind, int n) {
  final geometry = CubeGeometry.of(n);
  final stickers = <MeshPolygon>[];
  final backings = <MeshPolygon>[];
  final cell = 1 / n; // half-width of one facelet cell
  final half = cell * (1 - stickerGap(n));
  for (var i = 0; i < geometry.faceletCount; i++) {
    final face = geometry.faceOf(i);
    final (u, v) = kFaceAxes[face]!;
    final normal = faceNormal(face);
    final (px, py, pz) = geometry.positions[i];
    final centre = Vec3d(px / n, py / n, pz / n);
    stickers.add(
      MeshPolygon(
        outline: roundedOutline(_square(centre, u, v, half), 0.2),
        normal: normal,
        colorSlot: face.index,
        facelet: i,
      ),
    );
    // Slightly larger than the cell so neighbouring backings overlap.
    backings.add(
      MeshPolygon(
        outline: _square(centre - normal * 0.001, u, v, cell * 1.01),
        normal: normal,
        facelet: i,
      ),
    );
  }
  final body = [
    for (final face in Face.values)
      MeshPolygon(
        outline: _square(faceNormal(face) * 0.999, kFaceAxes[face]!.$1, kFaceAxes[face]!.$2, 1),
        normal: faceNormal(face),
      ),
  ];
  return PuzzleGeometry(
    kind: kind,
    body: body,
    stickers: stickers,
    backings: backings,
    colorSlotCount: 6,
    cornerRadiusFraction: 0.2,
    radius: boundingRadius(body),
  );
}

/// Square of half-width [half] around [centre], counter-clockwise from
/// outside: top-left, bottom-left, bottom-right, top-right.
List<Vec3d> _square(Vec3d centre, Vec3d u, Vec3d v, double half) => [
  centre - u * half + v * half,
  centre - u * half - v * half,
  centre + u * half - v * half,
  centre + u * half + v * half,
];
