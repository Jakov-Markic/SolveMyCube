import 'package:cube_core/cube_core.dart';

import '../puzzle_frame.dart';

/// Body-coloured square closing a cut between turning and resting layers.
class CutCap {
  const CutCap(this.outline, this.normal);

  final List<Vec3d> outline;
  final Vec3d normal;
}

/// One convex box of cubies during a turn: the turning slab, or the
/// resting layers below or above it.
class SliceGroup {
  const SliceGroup({
    required this.minDepth,
    required this.maxDepth,
    required this.isMoving,
    required this.centre,
    required this.caps,
  });

  /// Doubled cubie depths along the turn axis, inclusive.
  final int minDepth;
  final int maxDepth;
  final bool isMoving;
  final Vec3d centre;
  final List<CutCap> caps;

  bool contains(Vec3 cubie, TurnPose turn) {
    final (ax, ay, az) = turn.move.axis;
    final depth = cubie.$1 * ax + cubie.$2 * ay + cubie.$3 * az;
    return depth >= minDepth && depth <= maxDepth;
  }
}

/// Splits an N×N cube into up to three slabs for [turn].
List<SliceGroup> sliceGroups(TurnPose turn, int n) {
  final (lo, hi) = turn.depthRange;
  final outer = n - 1; // largest doubled cubie depth
  final axis = turn.axis;
  // Plane between doubled depths d and d+2 lies at (d + 1) / n.
  double plane(int depthBelow) => (depthBelow + 1) / n;
  CutCap cap(double at, Vec3d normal) => CutCap(_square(axis * at, axis), normal);

  final groups = <SliceGroup>[];
  void add(int min, int max, bool moving, List<CutCap> caps) {
    if (min > max) return;
    final mid = (plane(min - 2) + plane(max)) / 2;
    groups.add(
      SliceGroup(minDepth: min, maxDepth: max, isMoving: moving, centre: axis * mid, caps: caps),
    );
  }

  add(-outer, lo - 2, false, [cap(plane(lo - 2), axis)]);
  add(lo, hi, true, [
    if (lo > -outer) cap(plane(lo - 2), -axis),
    if (hi < outer) cap(plane(hi), axis),
  ]);
  add(hi + 2, outer, false, [cap(plane(hi), -axis)]);
  return groups;
}

/// Unit square (±1) in the plane through [centre] perpendicular to [axis].
List<Vec3d> _square(Vec3d centre, Vec3d axis) {
  final u = axis.x.abs() > 0.5 ? const Vec3d(0, 1, 0) : const Vec3d(1, 0, 0);
  final v = axis.cross(u);
  return [centre + u + v, centre - u + v, centre - u - v, centre + u - v];
}
