import '../puzzles/puzzle_kind.dart';
import 'cube_mesh.dart';
import 'minx_mesh.dart';
import 'pyraminx_mesh.dart';
import 'skewb_mesh.dart';
import 'vec3d.dart';

/// One flat polygon of a puzzle in 3D model space (roughly the unit ball).
class MeshPolygon {
  const MeshPolygon({
    required this.outline,
    required this.normal,
    this.colorSlot = -1,
    this.facelet = -1,
  });

  /// Convex outline, counter-clockwise seen from outside.
  final List<Vec3d> outline;

  /// Outward unit normal.
  final Vec3d normal;

  /// Index into the puzzle's colour slots (for a cube: `Face.index`),
  /// or -1 for body-coloured polygons.
  final int colorSlot;

  /// For cubes: the app-order facelet index this polygon belongs to, or -1.
  final int facelet;

  Vec3d get centre => Vec3d.centroid(outline);
}

/// Render geometry of a puzzle: body faces plus sticker polygons.
///
/// Built once per puzzle kind (cached) and never mutated, so screens can
/// share it. Colours are not part of the geometry; the app maps
/// [MeshPolygon.colorSlot] (or the cube facelet) to a colour.
class PuzzleGeometry {
  const PuzzleGeometry({
    required this.kind,
    required this.body,
    required this.stickers,
    required this.backings,
    required this.colorSlotCount,
    required this.cornerRadiusFraction,
    required this.radius,
  });

  final PuzzleKind kind;

  /// Body-coloured faces drawn behind the stickers when nothing turns.
  final List<MeshPolygon> body;

  /// Coloured stickers. For cubes, `stickers[i].facelet == i`.
  final List<MeshPolygon> stickers;

  /// For cubes: one body-coloured square per facelet (the cubie face behind
  /// the sticker), used instead of [body] while a layer turns. Empty for
  /// other puzzles.
  final List<MeshPolygon> backings;

  /// Distinct sticker colours in the solved state (cube: 6, Megaminx: 12).
  final int colorSlotCount;

  /// Sticker corner rounding, as a fraction of the shortest edge.
  final double cornerRadiusFraction;

  /// Largest distance of any vertex from the origin (for fitting the view).
  final double radius;

  /// The cube size when [kind] is an [NxN], else 0.
  int get cubeSize => switch (kind) {
    NxN(:final n) => n,
    _ => 0,
  };

  static final Map<String, PuzzleGeometry> _cache = {};

  /// Shared, cached geometry for [kind].
  static PuzzleGeometry of(PuzzleKind kind) => _cache.putIfAbsent(kind.id, () => _build(kind));

  static PuzzleGeometry _build(PuzzleKind kind) => switch (kind) {
    NxN(:final n) => buildCubeMesh(kind, n),
    Pyraminx(:final order) => buildPyraminxMesh(kind, order),
    Minx(:final variant) => buildMinxMesh(kind, variant),
    Skewb() => buildSkewbMesh(kind),
  };
}

/// Scales [points] towards their centroid by [factor] (sticker inset).
List<Vec3d> shrinkPolygon(List<Vec3d> points, double factor) {
  final c = Vec3d.centroid(points);
  return [for (final p in points) c.lerp(p, factor)];
}

/// Largest vertex distance from the origin over all [polygons].
double boundingRadius(Iterable<MeshPolygon> polygons) {
  var r = 0.0;
  for (final polygon in polygons) {
    for (final p in polygon.outline) {
      final l = p.length;
      if (l > r) r = l;
    }
  }
  return r;
}

/// Polygon outline with rounded corners: each corner is replaced by a short
/// quadratic arc of [segments] points. [fraction] is the corner radius as
/// a share of the shortest edge. Used once at build time, so stickers are
/// pre-triangulated and the painter never computes curves.
List<Vec3d> roundedOutline(List<Vec3d> points, double fraction, {int segments = 3}) {
  final n = points.length;
  var minEdge = double.infinity;
  for (var i = 0; i < n; i++) {
    final edge = (points[(i + 1) % n] - points[i]).length;
    if (edge < minEdge) minEdge = edge;
  }
  final r = minEdge * fraction;
  final out = <Vec3d>[];
  for (var i = 0; i < n; i++) {
    final p = points[i];
    final prev = points[(i + n - 1) % n];
    final next = points[(i + 1) % n];
    final a = p + (prev - p).normalized() * r;
    final b = p + (next - p).normalized() * r;
    for (var s = 0; s <= segments; s++) {
      final t = s / segments;
      // Quadratic Bézier a → p → b.
      final u = 1 - t;
      out.add(a * (u * u) + p * (2 * u * t) + b * (t * t));
    }
  }
  return out;
}
