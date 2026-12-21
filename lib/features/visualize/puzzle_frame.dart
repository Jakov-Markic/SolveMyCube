import 'package:cube_core/cube_core.dart';

/// A layer turn in progress: which stickers move and how far they have
/// turned (radians, right-hand rule about [axis]).
class TurnPose {
  TurnPose(this.move, this.cubeSize, this.angle)
    : axis = _axisOf(move),
      depthRange = move.depthRange(cubeSize),
      moving = _movingMask(move, cubeSize);

  TurnPose._copy(TurnPose from, this.angle)
    : move = from.move,
      cubeSize = from.cubeSize,
      axis = from.axis,
      depthRange = from.depthRange,
      moving = from.moving;

  final Move move;
  final int cubeSize;
  final double angle;
  final Vec3d axis;

  /// Doubled cubie depths along [axis] that turn (see `Move.depthRange`).
  final (int, int) depthRange;

  /// `moving[facelet]` is true when that facelet turns.
  final List<bool> moving;

  /// Full angle of [move]: a quarter turn clockwise is −90° about the axis.
  static double fullAngle(Move move) => switch (move.turns) {
    1 => -_quarter,
    3 => _quarter,
    _ => -2 * _quarter,
  };

  static const double _quarter = 1.5707963267948966;

  TurnPose withAngle(double next) => TurnPose._copy(this, next);

  static Vec3d _axisOf(Move move) {
    final (x, y, z) = move.axis;
    return Vec3d(x.toDouble(), y.toDouble(), z.toDouble());
  }

  static List<bool> _movingMask(Move move, int size) {
    final mask = List<bool>.filled(6 * size * size, false);
    for (final i in move.movingFacelets(size)) {
      mask[i] = true;
    }
    return mask;
  }
}

/// Everything the renderer needs for one frame. Colours are ARGB ints so
/// the renderer core stays free of Flutter types.
class PuzzleFrame {
  const PuzzleFrame({
    required this.geometry,
    required this.orientation,
    required this.stickerColors,
    required this.bodyColor,
    this.turn,
    this.highlights = const {},
    this.highlightColor = 0xFFF2555A,
    this.arrow,
  });

  final PuzzleGeometry geometry;
  final Quat orientation;

  /// One ARGB colour per sticker, in `geometry.stickers` order.
  final List<int> stickerColors;
  final int bodyColor;

  /// Cube layer turn in progress, or null at rest.
  final TurnPose? turn;

  /// Sticker indices drawn with a ring (selected or wrong stickers).
  final Set<int> highlights;
  final int highlightColor;

  /// Move whose direction arrow is drawn on the cube, or null.
  final Move? arrow;
}
