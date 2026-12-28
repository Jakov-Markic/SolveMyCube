import 'dart:math' as math;

import '../puzzles/puzzle_kind.dart';
import 'puzzle_geometry.dart';
import 'vec3d.dart';

/// Dodecahedral puzzles. Megaminx: per face a centre pentagon, 5 corner and
/// 5 edge stickers. Kilominx: 5 corner stickers only. Colour slots 0–11,
/// ordered so the faces most visible from the default camera come first.
PuzzleGeometry buildMinxMesh(PuzzleKind kind, MinxVariant variant) {
  final body = <MeshPolygon>[];
  final stickers = <MeshPolygon>[];
  final view = const Vec3d(0.51, 0.48, 0.71).normalized();
  final faces = _dodecahedronFaces()
    ..sort((a, b) => b.normal.dot(view).compareTo(a.normal.dot(view)));
  for (var f = 0; f < faces.length; f++) {
    final (normal: normal, points: points) = faces[f];
    body.add(MeshPolygon(outline: points, normal: normal));
    void add(List<Vec3d> outline, double inset) => stickers.add(
      MeshPolygon(
        outline: roundedOutline(shrinkPolygon(outline, inset), 0.14),
        normal: normal,
        colorSlot: f,
      ),
    );
    final c = Vec3d.centroid(points);
    // Megaminx cut: 1/3 along each edge; Kilominx corners meet the centre.
    final t = variant == MinxVariant.mega ? 0.33 : 0.5;
    final k = variant == MinxVariant.mega ? 0.48 : 0.0;
    final a = <Vec3d>[];
    final b = <Vec3d>[];
    final p = <Vec3d>[];
    for (var i = 0; i < 5; i++) {
      final next = points[(i + 1) % 5];
      a.add(points[i].lerp(next, t));
      b.add(next.lerp(points[i], t));
      p.add(c.lerp(points[i], k));
    }
    if (variant == MinxVariant.mega) add(p, 0.9);
    for (var j = 0; j < 5; j++) {
      final prev = (j + 4) % 5;
      if (variant == MinxVariant.mega) {
        add([points[j], a[j], p[j], b[prev]], 0.82);
        add([a[j], b[j], p[(j + 1) % 5], p[j]], 0.82);
      } else {
        add([points[j], a[j], c, b[prev]], 0.86);
      }
    }
  }
  return PuzzleGeometry(
    kind: kind,
    body: body,
    stickers: stickers,
    backings: const [],
    colorSlotCount: 12,
    cornerRadiusFraction: 0.14,
    radius: boundingRadius(body),
  );
}

List<({Vec3d normal, List<Vec3d> points})> _dodecahedronFaces() {
  final phi = (1 + math.sqrt(5)) / 2;
  final ip = 1 / phi;
  final verts = <Vec3d>[
    for (final x in [-1.0, 1.0])
      for (final y in [-1.0, 1.0])
        for (final z in [-1.0, 1.0]) Vec3d(x, y, z),
    for (final s1 in [-1.0, 1.0])
      for (final s2 in [-1.0, 1.0]) ...[
        Vec3d(0, s1 * ip, s2 * phi),
        Vec3d(s1 * ip, s2 * phi, 0),
        Vec3d(s1 * phi, 0, s2 * ip),
      ],
  ];
  final normals = <Vec3d>[
    for (final s1 in [-1.0, 1.0])
      for (final s2 in [-1.0, 1.0]) ...[
        Vec3d(0, s1 * phi, s2).normalized(),
        Vec3d(s1, 0, s2 * phi).normalized(),
        Vec3d(s1 * phi, s2, 0).normalized(),
      ],
  ];
  final scale = 1.18 / verts.first.length;
  return [for (final n in normals) (normal: n, points: _facePoints(verts, n, scale))];
}

/// The 5 vertices furthest along [n], sorted counter-clockwise around it.
List<Vec3d> _facePoints(List<Vec3d> verts, Vec3d n, double scale) {
  final top = [...verts]..sort((a, b) => b.dot(n).compareTo(a.dot(n)));
  final face = top.take(5).toList();
  final c = Vec3d.centroid(face);
  final u = (face.first - c).normalized();
  final v = n.cross(u);
  double angle(Vec3d p) => math.atan2((p - c).dot(v), (p - c).dot(u));
  face.sort((a, b) => angle(a).compareTo(angle(b)));
  return [for (final p in face) p * scale];
}
