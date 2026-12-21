import 'dart:math' as math;
import 'dart:ui';

import 'package:cube_core/cube_core.dart';

import '../puzzle_frame.dart';
import '../view_transform.dart';

/// Rings around highlighted stickers that face the camera.
void paintHighlights(Canvas canvas, ViewTransform view, PuzzleFrame frame) {
  if (frame.highlights.isEmpty) return;
  final paint = Paint()
    ..style = PaintingStyle.stroke
    ..strokeJoin = StrokeJoin.round
    ..strokeWidth = math.max(2, view.width / 70)
    ..color = Color(frame.highlightColor);
  for (final index in frame.highlights) {
    if (index < 0 || index >= frame.geometry.stickers.length) continue;
    final sticker = frame.geometry.stickers[index];
    final normal = view.toView(sticker.normal);
    final centre = view.toView(sticker.centre);
    if (!ViewTransform.facesCamera(centre, normal)) continue;
    canvas.drawPath(_pathOf(view, sticker.outline), paint);
  }
}

/// White arrow with a dark outline on the layer that [move] turns, pointing
/// the way it turns (cubes only; nothing for whole-cube rotations).
void paintMoveArrow(Canvas canvas, ViewTransform view, PuzzleFrame frame, Move move) {
  final n = frame.geometry.cubeSize;
  if (n == 0 || move.isRotation) return;
  final (ax, ay, az) = move.axis;
  final axis = Vec3d(ax.toDouble(), ay.toDouble(), az.toDouble());
  final face = _bestSideFace(view, axis);
  if (face == null) return;
  final (lo, hi) = move.depthRange(n);
  final along = (lo + hi) / 2 / n;
  final base = face + axis * along + face * 0.03;
  // A clockwise turn moves surface points along −(axis × normal).
  final sign = move.turns == 3 ? 1.0 : -1.0;
  final direction = axis.cross(face) * sign;
  final from = _screen(view, base - direction * 0.72);
  final to = _screen(view, base + direction * 0.62);
  _drawArrow(canvas, from, to, view.width);
}

/// Unit normal of the side face (perpendicular to [axis]) most facing the
/// camera, or null if none does.
Vec3d? _bestSideFace(ViewTransform view, Vec3d axis) {
  Vec3d? best;
  var bestZ = 0.05;
  for (final face in Face.values) {
    final n = faceNormal(face);
    if (n.dot(axis).abs() > 0.5) continue;
    final z = view.toView(n).z;
    if (z > bestZ) {
      bestZ = z;
      best = n;
    }
  }
  return best;
}

Offset _screen(ViewTransform view, Vec3d model) {
  final p = view.toView(model);
  return Offset(view.screenX(p.x, p.z), view.screenY(p.y, p.z));
}

void _drawArrow(Canvas canvas, Offset from, Offset to, double size) {
  final delta = to - from;
  final length = delta.distance;
  if (length < 1) return;
  final unit = delta / length;
  final normal = Offset(-unit.dy, unit.dx);
  final head = size * 0.05;
  final tip = to + unit * head * 0.6;
  final headPath = Path()
    ..moveTo(to.dx + normal.dx * head, to.dy + normal.dy * head)
    ..lineTo(tip.dx, tip.dy)
    ..lineTo(to.dx - normal.dx * head, to.dy - normal.dy * head)
    ..close();
  final outline = Paint()
    ..color = const Color(0xFF0B0F14)
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round
    ..style = PaintingStyle.stroke;
  canvas
    ..drawLine(from, to, outline..strokeWidth = size * 0.045)
    ..drawPath(headPath, outline..strokeWidth = size * 0.02)
    ..drawPath(headPath, Paint()..color = const Color(0xFF0B0F14));
  final white = Paint()
    ..color = const Color(0xFFFFFFFF)
    ..strokeCap = StrokeCap.round
    ..strokeWidth = size * 0.022;
  canvas
    ..drawLine(from, to, white)
    ..drawPath(headPath, Paint()..color = const Color(0xFFFFFFFF));
}

Path _pathOf(ViewTransform view, List<Vec3d> outline) {
  final path = Path();
  for (var i = 0; i < outline.length; i++) {
    final p = _screen(view, outline[i]);
    if (i == 0) {
      path.moveTo(p.dx, p.dy);
    } else {
      path.lineTo(p.dx, p.dy);
    }
  }
  return path..close();
}
