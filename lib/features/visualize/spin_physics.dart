import 'dart:math' as math;

import 'package:cube_core/cube_core.dart';

/// Radians of rotation per pixel dragged.
const double kRadiansPerPixel = 0.011;

/// "Fidget spinner" coasting: angular velocity (view space, rad/s) that
/// decays exponentially with [friction] (1/s) and is capped at [maxSpeed].
class SpinPhysics {
  SpinPhysics({this.friction = 1.2, this.maxSpeed = 12, this.stopSpeed = 0.05});

  /// Decay rate per second: ~1.2 for a long coast (preview), ~6 for painting.
  double friction;
  final double maxSpeed;

  /// Below this speed (rad/s) the spin stops.
  final double stopSpeed;

  Vec3d _omega = Vec3d.zero;

  Vec3d get angularVelocity => _omega;
  bool get isSpinning => _omega.length > 0;

  /// Rotation for a drag of ([dx], [dy]) pixels: dragging right turns the
  /// puzzle about the view's y axis, dragging down about its x axis.
  static Quat dragRotation(double dx, double dy) {
    final length = math.sqrt(dx * dx + dy * dy);
    if (length == 0) return Quat.identity;
    final axis = Vec3d(dy / length, dx / length, 0);
    return Quat.axisAngle(axis, length * kRadiansPerPixel);
  }

  /// Starts coasting from a release velocity in pixels per second.
  void fling(double vx, double vy) {
    var omega = Vec3d(vy, vx, 0) * kRadiansPerPixel;
    final speed = omega.length;
    if (speed > maxSpeed) omega = omega * (maxSpeed / speed);
    _omega = speed < stopSpeed ? Vec3d.zero : omega;
  }

  void stop() => _omega = Vec3d.zero;

  /// Advances by [dt] seconds and returns the view-space rotation to apply
  /// (identity when not spinning).
  Quat step(double dt) {
    final speed = _omega.length;
    if (speed == 0) return Quat.identity;
    final delta = Quat.axisAngle(_omega * (1 / speed), speed * dt);
    _omega = _omega * math.exp(-friction * dt);
    if (_omega.length < stopSpeed) _omega = Vec3d.zero;
    return delta;
  }
}
