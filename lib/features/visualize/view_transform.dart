import 'dart:math' as math;
import 'dart:typed_data';

import 'package:cube_core/cube_core.dart';

/// Light direction in view space (design: (−0.45, 0.85, 0.55)).
final Vec3d kLightDirection = const Vec3d(-0.45, 0.85, 0.55).normalized();

/// Camera distance in model units; small enough for a light perspective.
const double kCameraDistance = 6;

/// Share of the shorter side the puzzle fills.
const double kFillFraction = 0.92;

/// Rotation (as a row-major 3×3 matrix) plus perspective projection from
/// model space to widget pixels. Pure maths, so hit tests are unit-testable.
class ViewTransform {
  ViewTransform({
    required Quat orientation,
    required this.width,
    required this.height,
    required double modelRadius,
  }) : matrix = matrixOf(orientation) {
    final maxScale = kCameraDistance / (kCameraDistance - modelRadius);
    pixelsPerUnit = math.min(width, height) / 2 * kFillFraction / (modelRadius * maxScale);
  }

  final double width;
  final double height;
  final Float64List matrix;
  late final double pixelsPerUnit;

  double get centreX => width / 2;
  double get centreY => height / 2;

  /// Row-major rotation matrix of a unit quaternion.
  static Float64List matrixOf(Quat q) {
    final (w, x, y, z) = (q.w, q.x, q.y, q.z);
    // dart format off
    return Float64List.fromList([
      1 - 2 * (y * y + z * z), 2 * (x * y - w * z), 2 * (x * z + w * y),
      2 * (x * y + w * z), 1 - 2 * (x * x + z * z), 2 * (y * z - w * x),
      2 * (x * z - w * y), 2 * (y * z + w * x), 1 - 2 * (x * x + y * y),
    ]);
    // dart format on
  }

  /// Rotates a model point into view space.
  Vec3d toView(Vec3d p) => Vec3d(
    matrix[0] * p.x + matrix[1] * p.y + matrix[2] * p.z,
    matrix[3] * p.x + matrix[4] * p.y + matrix[5] * p.z,
    matrix[6] * p.x + matrix[7] * p.y + matrix[8] * p.z,
  );

  /// Screen x of a view-space point.
  double screenX(double vx, double vz) => centreX + vx * _perspective(vz) * pixelsPerUnit;

  /// Screen y of a view-space point (screen y grows downwards).
  double screenY(double vy, double vz) => centreY - vy * _perspective(vz) * pixelsPerUnit;

  /// Whether a polygon at view-space [point] with view-space [normal]
  /// faces the camera (which sits at (0, 0, [kCameraDistance])).
  static bool facesCamera(Vec3d point, Vec3d normal) =>
      normal.x * -point.x + normal.y * -point.y + normal.z * (kCameraDistance - point.z) > 1e-6;

  double _perspective(double vz) => kCameraDistance / (kCameraDistance - vz);
}

/// Flat shading factor for a view-space normal: 0.58 + 0.42·max(0, n·L).
double shadeFactor(double nx, double ny, double nz) {
  final d = nx * kLightDirection.x + ny * kLightDirection.y + nz * kLightDirection.z;
  return 0.58 + 0.42 * (d > 0 ? d : 0);
}

/// Multiplies an ARGB colour's RGB by [k] (0–1).
int shadeArgb(int argb, double k) {
  final r = ((argb >> 16) & 0xFF) * k;
  final g = ((argb >> 8) & 0xFF) * k;
  final b = (argb & 0xFF) * k;
  return (argb & 0xFF000000) | (r.round() << 16) | (g.round() << 8) | b.round();
}
