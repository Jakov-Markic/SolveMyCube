import '../model/face.dart';
import '../model/geometry.dart';

/// One turn in standard notation, for a cube of any size.
///
/// Supported tokens: face turns `U D F B R L`, wide turns `u d f b r l` or
/// `Uw ...` (outer two layers), slices `M E S` (every inner layer), and
/// whole-cube rotations `x y z`; each optionally followed by `'`, `2` or
/// `2'`.
class Move {
  const Move._(this.token, this.axis, this.fromLayer, this.toLayer, this.turns);

  /// The token this move was parsed from, normalised (for example `R'`).
  final String token;

  /// Unit axis the layers turn about; turns are clockwise seen from here.
  final Vec3 axis;

  /// Layers affected, counted 1-based from the [axis] side. `toLayer == 0`
  /// means "through the last layer" (whole-cube rotation); `-1` means "up
  /// to the second-last layer" (slice moves).
  final int fromLayer;
  final int toLayer;

  /// Clockwise quarter turns: 1, 2 or 3.
  final int turns;

  static final RegExp _pattern = RegExp(r"^([UDFBRLudfbrlMESxyz])(w?)(2'?|'|)$");

  /// Parses one move token. Throws [FormatException] if it is not valid.
  factory Move.parse(String token) {
    final match = _pattern.firstMatch(token);
    if (match == null) throw FormatException('Unknown move "$token"');
    final letter = match.group(1)!;
    final wideSuffix = match.group(2)!.isNotEmpty;
    final suffix = match.group(3)!;
    final turns = switch (suffix) {
      '' => 1,
      "'" => 3,
      _ => 2, // "2" and "2'"
    };
    final turnSuffix = switch (turns) {
      1 => '',
      3 => "'",
      _ => '2',
    };

    if (wideSuffix && !'UDFBRL'.contains(letter)) {
      throw FormatException('Unknown move "$token"');
    }

    if ('UDFBRL'.contains(letter)) {
      final axis = kFaceNormals[Face.fromLetter(letter)]!;
      return wideSuffix
          ? Move._('${letter}w$turnSuffix', axis, 1, 2, turns)
          : Move._('$letter$turnSuffix', axis, 1, 1, turns);
    }
    if ('udfbrl'.contains(letter)) {
      final axis = kFaceNormals[Face.fromLetter(letter.toUpperCase())]!;
      return Move._('$letter$turnSuffix', axis, 1, 2, turns);
    }
    final (Vec3 axis, int from, int to) = switch (letter) {
      'M' => (kFaceNormals[Face.L]!, 2, -1),
      'E' => (kFaceNormals[Face.D]!, 2, -1),
      'S' => (kFaceNormals[Face.F]!, 2, -1),
      'x' => (kFaceNormals[Face.R]!, 1, 0),
      'y' => (kFaceNormals[Face.U]!, 1, 0),
      _ => (kFaceNormals[Face.F]!, 1, 0), // z
    };
    return Move._('$letter$turnSuffix', axis, from, to, turns);
  }

  /// The move that undoes this one.
  Move get inverse => Move.parse(turns == 2 ? token : (turns == 1 ? "$token'" : _base));

  /// Whether this is a whole-cube rotation (`x`, `y`, `z`).
  bool get isRotation => toLayer == 0;

  String get _base => token.endsWith("'") ? token.substring(0, token.length - 1) : token;

  /// Facelet permutation for a cube of [size]: `result[target] = source`.
  /// Cached per size and token.
  List<int> permutation(int size) => _permutations.putIfAbsent((size, token), () => _build(size));

  static final Map<(int, String), List<int>> _permutations = {};

  /// Cubie depths along [axis] that turn, in `CubeGeometry`'s doubled
  /// coordinates: a cubie turns when `lo <= dot(cubie, axis) <= hi`.
  (int lo, int hi) depthRange(int size) {
    final last = switch (toLayer) {
      0 => size,
      -1 => size - 1,
      _ => toLayer,
    };
    if (last < fromLayer) {
      throw ArgumentError('Move $token has no layers on a ${size}x$size cube');
    }
    // Layer k (1-based from the axis side) has cubie coordinate n+1-2k.
    return (size + 1 - 2 * last, size + 1 - 2 * fromLayer);
  }

  /// Facelet indices that move with this turn on a cube of [size]
  /// (used to animate only the turning layers).
  List<int> movingFacelets(int size) {
    final geometry = CubeGeometry.of(size);
    final (lo, hi) = depthRange(size);
    return [
      for (var i = 0; i < geometry.faceletCount; i++)
        if (dot(geometry.cubieOf(i), axis) >= lo && dot(geometry.cubieOf(i), axis) <= hi) i,
    ];
  }

  List<int> _build(int size) {
    final geometry = CubeGeometry.of(size);
    final (lo, hi) = depthRange(size);

    final perm = List<int>.generate(geometry.faceletCount, (i) => i);
    for (var i = 0; i < geometry.faceletCount; i++) {
      final depth = dot(geometry.cubieOf(i), axis);
      if (depth < lo || depth > hi) continue;
      var position = geometry.positions[i];
      for (var t = 0; t < turns; t++) {
        position = rotateClockwise(position, axis);
      }
      perm[geometry.indexAt(position)] = i;
    }
    return List.unmodifiable(perm);
  }

  @override
  bool operator ==(Object other) => other is Move && other.token == token;

  @override
  int get hashCode => token.hashCode;

  @override
  String toString() => token;
}

/// Splits a space-separated algorithm into moves. Empty input gives `[]`.
List<Move> parseAlgorithm(String algorithm) => algorithm
    .trim()
    .split(RegExp(r'\s+'))
    .where((token) => token.isNotEmpty)
    .map(Move.parse)
    .toList();
