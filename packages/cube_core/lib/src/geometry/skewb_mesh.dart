import '../model/face.dart';
import '../puzzles/puzzle_kind.dart';
import 'cube_mesh.dart';
import 'puzzle_geometry.dart';
import 'vec3d.dart';

/// Skewb: per face one centre square (rotated 45°) and four corner
/// triangles. Colour slots are `Face.index`.
PuzzleGeometry buildSkewbMesh(PuzzleKind kind) {
  final body = <MeshPolygon>[];
  final stickers = <MeshPolygon>[];
  for (final face in Face.values) {
    final n = faceNormal(face);
    final (u, v) = kFaceAxes[face]!;
    final corners = [n - u + v, n - u - v, n + u - v, n + u + v];
    body.add(MeshPolygon(outline: corners, normal: n));
    final mids = [n + v, n - u, n - v, n + u];
    void add(List<Vec3d> points, double inset) => stickers.add(
      MeshPolygon(
        outline: roundedOutline(shrinkPolygon(points, inset), 0.14),
        normal: n,
        colorSlot: face.index,
      ),
    );
    add(mids, 0.9);
    for (var k = 0; k < 4; k++) {
      add([corners[k], mids[(k + 1) % 4], mids[k]], 0.8);
    }
  }
  return PuzzleGeometry(
    kind: kind,
    body: body,
    stickers: stickers,
    backings: const [],
    colorSlotCount: 6,
    cornerRadiusFraction: 0.14,
    radius: boundingRadius(body),
  );
}
