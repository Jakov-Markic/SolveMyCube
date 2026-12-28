import 'dart:math' as math;

import '../puzzles/puzzle_kind.dart';
import 'puzzle_geometry.dart';
import 'vec3d.dart';

/// Regular tetrahedron with [order] stickers per edge (3 = Pyraminx,
/// 4 = Master Pyraminx). Colour slots 0–3, one per face.
PuzzleGeometry buildPyraminxMesh(PuzzleKind kind, int order) {
  const edge = 2.3;
  final r = edge / math.sqrt(3);
  final h = edge * math.sqrt(2 / 3);
  final raw = <Vec3d>[
    Vec3d(0, h, 0),
    for (var i = 0; i < 3; i++)
      Vec3d(
        r * math.cos(math.pi / 2 + i * 2 * math.pi / 3),
        0,
        r * math.sin(math.pi / 2 + i * 2 * math.pi / 3),
      ),
  ];
  final c = Vec3d.centroid(raw);
  final v = [for (final p in raw) p - c];
  final faces = [
    [v[0], v[1], v[2]],
    [v[0], v[2], v[3]],
    [v[0], v[3], v[1]],
    [v[1], v[3], v[2]],
  ];
  final body = <MeshPolygon>[];
  final stickers = <MeshPolygon>[];
  for (var f = 0; f < faces.length; f++) {
    var tri = faces[f];
    var normal = (tri[1] - tri[0]).cross(tri[2] - tri[0]).normalized();
    if (normal.dot(Vec3d.centroid(tri)) < 0) {
      tri = [tri[0], tri[2], tri[1]];
      normal = -normal;
    }
    body.add(MeshPolygon(outline: tri, normal: normal));
    Vec3d at(int i, int j) =>
        tri[0] + (tri[1] - tri[0]) * (i / order) + (tri[2] - tri[0]) * (j / order);
    void add(List<Vec3d> points) => stickers.add(
      MeshPolygon(
        outline: roundedOutline(shrinkPolygon(points, 0.8), 0.16),
        normal: normal,
        colorSlot: f,
      ),
    );
    for (var i = 0; i < order; i++) {
      for (var j = 0; j < order - i; j++) {
        add([at(i, j), at(i + 1, j), at(i, j + 1)]);
        if (i + j <= order - 2) {
          add([at(i + 1, j), at(i + 1, j + 1), at(i, j + 1)]);
        }
      }
    }
  }
  return PuzzleGeometry(
    kind: kind,
    body: body,
    stickers: stickers,
    backings: const [],
    colorSlotCount: 4,
    cornerRadiusFraction: 0.16,
    radius: boundingRadius(body),
  );
}
