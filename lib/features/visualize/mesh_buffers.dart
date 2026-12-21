import 'dart:typed_data';

import 'package:cube_core/cube_core.dart';

/// Flat, preallocated copy of a [PuzzleGeometry] for the per-frame loop:
/// model vertices, polygon ranges and normals, plus output buffers for one
/// batched `drawVertices` call. Polygon order: stickers, backings, body.
class MeshBuffers {
  MeshBuffers(this.geometry)
    : stickerCount = geometry.stickers.length,
      backingCount = geometry.backings.length {
    final polygons = [...geometry.stickers, ...geometry.backings, ...geometry.body];
    polygonCount = polygons.length;
    starts = Int32List(polygonCount);
    lengths = Int32List(polygonCount);
    normals = Float64List(polygonCount * 3);
    var vertexTotal = 0;
    var triangleTotal = 0;
    for (var i = 0; i < polygonCount; i++) {
      starts[i] = vertexTotal;
      lengths[i] = polygons[i].outline.length;
      vertexTotal += lengths[i];
      triangleTotal += lengths[i] - 2;
      final n = polygons[i].normal;
      normals.setAll(i * 3, [n.x, n.y, n.z]);
    }
    model = Float64List(vertexTotal * 3);
    var k = 0;
    for (final polygon in polygons) {
      for (final p in polygon.outline) {
        model[k++] = p.x;
        model[k++] = p.y;
        model[k++] = p.z;
      }
    }
    // Room for every polygon plus 4 cut caps (2 triangles each).
    final capacity = (triangleTotal + _capTriangles) * 3;
    positions = Float32List(capacity * 2);
    colors = Int32List(capacity);
    scratch = Float32List(_maxOutline * 2);
  }

  static const int _capTriangles = 8;
  static const int _maxOutline = 64;

  final PuzzleGeometry geometry;
  final int stickerCount;
  final int backingCount;
  late final int polygonCount;

  late final Int32List starts;
  late final Int32List lengths;
  late final Float64List normals;
  late final Float64List model;

  /// Output triangles (x, y per vertex) and per-vertex colours.
  late final Float32List positions;
  late final Int32List colors;

  /// Screen points of the polygon being emitted.
  late final Float32List scratch;

  /// Vertices written into [positions] this frame.
  int vertexCount = 0;

  int backingIndex(int facelet) => stickerCount + facelet;
  int bodyIndex(int face) => stickerCount + backingCount + face;
  int get bodyCount => polygonCount - stickerCount - backingCount;

  void reset() => vertexCount = 0;

  /// Appends a fan triangulation of [count] screen points in [scratch].
  void emitFan(int count, int argb) {
    for (var t = 1; t < count - 1; t++) {
      _emit(0, argb);
      _emit(t, argb);
      _emit(t + 1, argb);
    }
  }

  void _emit(int point, int argb) {
    if (vertexCount >= colors.length) return; // never expected; stay safe
    positions[vertexCount * 2] = scratch[point * 2];
    positions[vertexCount * 2 + 1] = scratch[point * 2 + 1];
    colors[vertexCount] = argb;
    vertexCount++;
  }
}
