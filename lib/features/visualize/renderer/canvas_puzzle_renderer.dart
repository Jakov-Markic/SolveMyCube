import 'dart:typed_data';
import 'dart:ui';

import 'package:cube_core/cube_core.dart';

import '../mesh_buffers.dart';
import '../puzzle_frame.dart';
import '../view_transform.dart';
import 'cut_caps.dart';
import 'overlay_painter.dart';
import 'puzzle_renderer.dart';

/// Pure-Dart renderer: rotate → back-face cull → flat shade → one
/// `drawVertices` call. No GL context, no assets, so the first frame is
/// immediate (DESIGN_IMPLEMENTATION_PLAN.md §1).
class CanvasPuzzleRenderer implements PuzzleRenderer {
  final Map<String, MeshBuffers> _meshes = {};
  final Paint _paint = Paint();

  MeshBuffers _meshFor(PuzzleGeometry geometry) =>
      _meshes.putIfAbsent(geometry.kind.id, () => MeshBuffers(geometry));

  @override
  void paint(Canvas canvas, Size size, PuzzleFrame frame) {
    if (size.isEmpty) return;
    final mesh = _meshFor(frame.geometry)..reset();
    final view = _transform(frame, size);
    final turn = frame.turn;
    if (turn == null || frame.geometry.backings.isEmpty) {
      _emitAtRest(mesh, view, frame);
    } else {
      _emitTurning(mesh, view, frame, turn);
    }
    if (mesh.vertexCount > 0) {
      final vertices = Vertices.raw(
        VertexMode.triangles,
        Float32List.sublistView(mesh.positions, 0, mesh.vertexCount * 2),
        colors: Int32List.sublistView(mesh.colors, 0, mesh.vertexCount),
      );
      canvas.drawVertices(vertices, BlendMode.dst, _paint);
      vertices.dispose();
    }
    if (turn == null) {
      paintHighlights(canvas, view, frame);
      final arrow = frame.arrow;
      if (arrow != null) paintMoveArrow(canvas, view, frame, arrow);
    }
  }

  @override
  int? hitTest(Offset point, Size size, PuzzleFrame frame) {
    final mesh = _meshFor(frame.geometry);
    final view = _transform(frame, size);
    final useBackings = frame.geometry.backings.isNotEmpty;
    int? best;
    var bestDepth = double.negativeInfinity;
    for (var s = 0; s < mesh.stickerCount; s++) {
      final polygon = useBackings ? mesh.backingIndex(s) : s;
      final count = _project(mesh, polygon, view.matrix, view);
      if (count == 0 || !_contains(mesh.scratch, count, point)) continue;
      final depth = _lastDepth;
      if (depth > bestDepth) {
        bestDepth = depth;
        best = s;
      }
    }
    return best;
  }

  ViewTransform _transform(PuzzleFrame frame, Size size) => ViewTransform(
    orientation: frame.orientation,
    width: size.width,
    height: size.height,
    modelRadius: frame.geometry.radius,
  );

  void _emitAtRest(MeshBuffers mesh, ViewTransform view, PuzzleFrame frame) {
    for (var b = 0; b < mesh.bodyCount; b++) {
      _emitPolygon(mesh, mesh.bodyIndex(b), view.matrix, view, frame.bodyColor);
    }
    for (var s = 0; s < mesh.stickerCount; s++) {
      _emitPolygon(mesh, s, view.matrix, view, frame.stickerColors[s]);
    }
  }

  /// Cube with a turning slab: draws the static part(s) and the slab as
  /// separate convex boxes, farthest first, with body-coloured cut caps.
  void _emitTurning(MeshBuffers mesh, ViewTransform view, PuzzleFrame frame, TurnPose turn) {
    final turnMatrix = ViewTransform.matrixOf(Quat.axisAngle(turn.axis, turn.angle));
    final turned = _multiply(view.matrix, turnMatrix);
    final groups = sliceGroups(turn, frame.geometry.cubeSize)
      ..sort((a, b) => view.toView(a.centre).z.compareTo(view.toView(b.centre).z));
    final cube = CubeGeometry.of(turn.cubeSize);
    for (final group in groups) {
      final matrix = group.isMoving ? turned : view.matrix;
      for (final cap in group.caps) {
        _emitCap(mesh, cap, matrix, view, frame.bodyColor);
      }
      for (var f = 0; f < mesh.stickerCount; f++) {
        if (!group.contains(cube.cubieOf(f), turn)) continue;
        _emitPolygon(mesh, mesh.backingIndex(f), matrix, view, frame.bodyColor);
        _emitPolygon(mesh, f, matrix, view, frame.stickerColors[f]);
      }
    }
  }

  void _emitPolygon(
    MeshBuffers mesh,
    int polygon,
    Float64List matrix,
    ViewTransform view,
    int argb,
  ) {
    final count = _project(mesh, polygon, matrix, view);
    if (count == 0) return;
    mesh.emitFan(count, shadeArgb(argb, shadeFactor(_nx, _ny, _nz)));
  }

  void _emitCap(MeshBuffers mesh, CutCap cap, Float64List matrix, ViewTransform view, int argb) {
    final n = _rotate(matrix, cap.normal);
    final first = _rotate(matrix, cap.outline.first);
    if (!ViewTransform.facesCamera(first, n)) return;
    for (var i = 0; i < cap.outline.length; i++) {
      final p = _rotate(matrix, cap.outline[i]);
      mesh.scratch[i * 2] = view.screenX(p.x, p.z);
      mesh.scratch[i * 2 + 1] = view.screenY(p.y, p.z);
    }
    mesh.emitFan(cap.outline.length, shadeArgb(argb, shadeFactor(n.x, n.y, n.z)));
  }

  // Normal and centroid depth of the last projected polygon.
  double _nx = 0, _ny = 0, _nz = 0, _lastDepth = 0;

  /// Projects polygon [polygon] into `mesh.scratch`; returns its vertex
  /// count, or 0 when it faces away from the camera.
  int _project(MeshBuffers mesh, int polygon, Float64List m, ViewTransform view) {
    final ni = polygon * 3;
    final (nx0, ny0, nz0) = (mesh.normals[ni], mesh.normals[ni + 1], mesh.normals[ni + 2]);
    _nx = m[0] * nx0 + m[1] * ny0 + m[2] * nz0;
    _ny = m[3] * nx0 + m[4] * ny0 + m[5] * nz0;
    _nz = m[6] * nx0 + m[7] * ny0 + m[8] * nz0;
    final start = mesh.starts[polygon];
    final count = mesh.lengths[polygon];
    var depthSum = 0.0;
    for (var i = 0; i < count; i++) {
      final k = (start + i) * 3;
      final (x, y, z) = (mesh.model[k], mesh.model[k + 1], mesh.model[k + 2]);
      final vx = m[0] * x + m[1] * y + m[2] * z;
      final vy = m[3] * x + m[4] * y + m[5] * z;
      final vz = m[6] * x + m[7] * y + m[8] * z;
      if (i == 0 && _nx * -vx + _ny * -vy + _nz * (kCameraDistance - vz) <= 1e-6) {
        return 0; // back-face cull
      }
      depthSum += vz;
      mesh.scratch[i * 2] = view.screenX(vx, vz);
      mesh.scratch[i * 2 + 1] = view.screenY(vy, vz);
    }
    _lastDepth = depthSum / count;
    return count;
  }

  static Vec3d _rotate(Float64List m, Vec3d p) => Vec3d(
    m[0] * p.x + m[1] * p.y + m[2] * p.z,
    m[3] * p.x + m[4] * p.y + m[5] * p.z,
    m[6] * p.x + m[7] * p.y + m[8] * p.z,
  );

  static Float64List _multiply(Float64List a, Float64List b) {
    final out = Float64List(9);
    for (var r = 0; r < 3; r++) {
      for (var c = 0; c < 3; c++) {
        out[r * 3 + c] = a[r * 3] * b[c] + a[r * 3 + 1] * b[3 + c] + a[r * 3 + 2] * b[6 + c];
      }
    }
    return out;
  }

  /// Point-in-convex-polygon test on screen points (either winding).
  static bool _contains(Float32List pts, int count, Offset p) {
    var sign = 0;
    for (var i = 0; i < count; i++) {
      final j = (i + 1) % count;
      final cross =
          (pts[j * 2] - pts[i * 2]) * (p.dy - pts[i * 2 + 1]) -
          (pts[j * 2 + 1] - pts[i * 2 + 1]) * (p.dx - pts[i * 2]);
      if (cross.abs() < 1e-9) continue;
      final s = cross > 0 ? 1 : -1;
      if (sign == 0) {
        sign = s;
      } else if (s != sign) {
        return false;
      }
    }
    return true;
  }
}
