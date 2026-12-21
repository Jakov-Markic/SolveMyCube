import '../moves/move.dart';

/// Which part of the cube a move turns.
// dart format off
enum MoveTarget {
  up('Up', 'top'),          down('Down', 'bottom'),        front('Front', 'front'),
  back('Back', 'back'),     right('Right', 'right'),       left('Left', 'left'),
  middle('Middle', 'middle'), equator('Equator', 'equator'), standing('Standing', 'standing'),
  wholeX('Whole cube', 'whole cube'), wholeY('Whole cube', 'whole cube'),
  wholeZ('Whole cube', 'whole cube');
  // dart format on

  const MoveTarget(this.title, this.layerName);

  /// Capitalised name, for example `Right`.
  final String title;

  /// Lower-case layer name used in sentences, for example `right`.
  final String layerName;
}

enum TurnDirection { clockwise, counterClockwise, half }

/// A move token explained in plain words, for the current-move card and the
/// notation sheet. English only for now (localisation is task D5-2).
class MoveDescription {
  const MoveDescription({
    required this.token,
    required this.target,
    required this.direction,
    required this.isWide,
  });

  /// Parses a move token such as `R'`, `U2`, `r`, `Rw`, `M` or `x`.
  /// Throws [FormatException] for anything [Move.parse] rejects.
  factory MoveDescription.parse(String token) {
    final move = Move.parse(token);
    final letter = move.token[0];
    final target = switch (letter.toUpperCase()) {
      'U' => MoveTarget.up,
      'D' => MoveTarget.down,
      'F' => MoveTarget.front,
      'B' => MoveTarget.back,
      'R' => MoveTarget.right,
      'L' => MoveTarget.left,
      'M' => MoveTarget.middle,
      'E' => MoveTarget.equator,
      'S' => MoveTarget.standing,
      _ => switch (letter) {
        'x' => MoveTarget.wholeX,
        'y' => MoveTarget.wholeY,
        _ => MoveTarget.wholeZ,
      },
    };
    final direction = switch (move.turns) {
      1 => TurnDirection.clockwise,
      3 => TurnDirection.counterClockwise,
      _ => TurnDirection.half,
    };
    final isWide = move.token.contains('w') || 'udfbrl'.contains(letter);
    return MoveDescription(token: move.token, target: target, direction: direction, isWide: isWide);
  }

  final String token;
  final MoveTarget target;
  final TurnDirection direction;
  final bool isWide;

  bool get isRotation => switch (target) {
    MoveTarget.wholeX || MoveTarget.wholeY || MoveTarget.wholeZ => true,
    _ => false,
  };

  String get _directionText => switch (direction) {
    TurnDirection.clockwise => 'clockwise',
    TurnDirection.counterClockwise => 'counter-clockwise',
    TurnDirection.half => 'half turn',
  };

  /// Short title, for example `Right face · counter-clockwise`.
  String get title {
    if (isRotation) return 'Whole cube · $_directionText';
    final part = switch (target) {
      MoveTarget.middle || MoveTarget.equator || MoveTarget.standing => '${target.title} slice',
      _ => isWide ? '${target.title} two layers' : '${target.title} face',
    };
    return '$part · $_directionText';
  }

  /// One sentence on how to do it.
  String get sentence {
    final amount = direction == TurnDirection.half ? '180°' : '90°';
    final how = switch (direction) {
      TurnDirection.clockwise => 'clockwise',
      TurnDirection.counterClockwise => 'counter-clockwise',
      TurnDirection.half => 'either way',
    };
    if (isRotation) {
      final like = switch (target) {
        MoveTarget.wholeX => 'like R',
        MoveTarget.wholeY => 'like U',
        _ => 'like F',
      };
      return 'Rotate the whole cube $amount $how, $like.';
    }
    final layers = isWide ? 'the ${target.layerName} two layers' : 'the ${target.layerName} layer';
    final view = switch (target) {
      MoveTarget.middle => ', following L',
      MoveTarget.equator => ', following D',
      MoveTarget.standing => ', following F',
      _ => ', looking straight at that face',
    };
    return 'Turn $layers $amount $how$view.';
  }
}
