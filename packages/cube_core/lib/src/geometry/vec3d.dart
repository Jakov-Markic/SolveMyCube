import 'dart:math' as math;

/// Immutable double 3D vector for render geometry. Axes match
/// `CubeGeometry`: +x = R, +y = U, +z = F.
class Vec3d {
  const Vec3d(this.x, this.y, this.z);

  static const Vec3d zero = Vec3d(0, 0, 0);

  final double x;
  final double y;
  final double z;

  Vec3d operator +(Vec3d o) => Vec3d(x + o.x, y + o.y, z + o.z);
  Vec3d operator -(Vec3d o) => Vec3d(x - o.x, y - o.y, z - o.z);
  Vec3d operator *(double s) => Vec3d(x * s, y * s, z * s);
  Vec3d operator -() => Vec3d(-x, -y, -z);

  double dot(Vec3d o) => x * o.x + y * o.y + z * o.z;

  Vec3d cross(Vec3d o) => Vec3d(y * o.z - z * o.y, z * o.x - x * o.z, x * o.y - y * o.x);

  double get length => math.sqrt(x * x + y * y + z * z);

  Vec3d normalized() {
    final l = length;
    return l == 0 ? this : this * (1 / l);
  }

  Vec3d lerp(Vec3d to, double t) => this + (to - this) * t;

  /// Rotates this vector by [angle] radians about the unit [axis]
  /// (right-hand rule; Rodrigues' formula).
  Vec3d rotated(Vec3d axis, double angle) {
    final c = math.cos(angle);
    final s = math.sin(angle);
    return this * c + axis.cross(this) * s + axis * (axis.dot(this) * (1 - c));
  }

  static Vec3d centroid(List<Vec3d> points) {
    var sum = zero;
    for (final p in points) {
      sum = sum + p;
    }
    return sum * (1 / points.length);
  }

  @override
  bool operator ==(Object other) => other is Vec3d && other.x == x && other.y == y && other.z == z;

  @override
  int get hashCode => Object.hash(x, y, z);

  @override
  String toString() =>
      '(${x.toStringAsFixed(3)}, ${y.toStringAsFixed(3)}, ${z.toStringAsFixed(3)})';
}

/// Unit quaternion for puzzle orientation (no gimbal lock).
class Quat {
  const Quat(this.w, this.x, this.y, this.z);

  static const Quat identity = Quat(1, 0, 0, 0);

  final double w;
  final double x;
  final double y;
  final double z;

  /// Rotation of [angle] radians about the unit [axis].
  factory Quat.axisAngle(Vec3d axis, double angle) {
    final half = angle / 2;
    final s = math.sin(half);
    return Quat(math.cos(half), axis.x * s, axis.y * s, axis.z * s);
  }

  /// The default camera of the designs: yaw about +y first, then pitch
  /// about +x (same as `rot()` in the Figma plugin's puzzle3d.js).
  factory Quat.yawPitch(double yaw, double pitch) =>
      Quat.axisAngle(const Vec3d(1, 0, 0), pitch) * Quat.axisAngle(const Vec3d(0, 1, 0), yaw);

  /// Composition: `(a * b).rotate(v) == a.rotate(b.rotate(v))`.
  Quat operator *(Quat o) => Quat(
    w * o.w - x * o.x - y * o.y - z * o.z,
    w * o.x + x * o.w + y * o.z - z * o.y,
    w * o.y - x * o.z + y * o.w + z * o.x,
    w * o.z + x * o.y - y * o.x + z * o.w,
  );

  Quat normalized() {
    final l = math.sqrt(w * w + x * x + y * y + z * z);
    return Quat(w / l, x / l, y / l, z / l);
  }

  Vec3d rotate(Vec3d v) {
    // v' = v + 2w(q × v) + 2 q × (q × v), with q = (x, y, z).
    final q = Vec3d(x, y, z);
    final t = q.cross(v) * 2;
    return v + t * w + q.cross(t);
  }

  /// Spherical interpolation along the shortest arc.
  Quat slerp(Quat to, double t) {
    var cosHalf = w * to.w + x * to.x + y * to.y + z * to.z;
    var target = to;
    if (cosHalf < 0) {
      cosHalf = -cosHalf;
      target = Quat(-to.w, -to.x, -to.y, -to.z);
    }
    if (cosHalf > 0.9995) {
      return Quat(
        w + (target.w - w) * t,
        x + (target.x - x) * t,
        y + (target.y - y) * t,
        z + (target.z - z) * t,
      ).normalized();
    }
    final half = math.acos(cosHalf);
    final sinHalf = math.sin(half);
    final a = math.sin((1 - t) * half) / sinHalf;
    final b = math.sin(t * half) / sinHalf;
    return Quat(
      w * a + target.w * b,
      x * a + target.x * b,
      y * a + target.y * b,
      z * a + target.z * b,
    );
  }
}
