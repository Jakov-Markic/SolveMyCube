/// Every twisty puzzle the app knows how to show.
///
/// Pure data: names and identity only. Geometry lives in
/// `geometry/puzzle_geometry.dart`, capabilities in `puzzle_catalog.dart`.
sealed class PuzzleKind {
  const PuzzleKind();

  /// Stable id used in routes and caches, for example `nxn-3` or `megaminx`.
  String get id;

  /// Short display name, for example `3×3` or `Pyraminx`.
  String get shortName;

  /// Full display name, for example `3×3 Rubik's Cube`.
  String get name => shortName;

  @override
  bool operator ==(Object other) => other is PuzzleKind && other.id == id;

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() => id;
}

/// An N×N×N cube (2 ≤ n ≤ 11 in the catalogue).
final class NxN extends PuzzleKind {
  const NxN(this.n) : assert(n >= 2);

  final int n;

  @override
  String get id => 'nxn-$n';

  @override
  String get shortName => '$n×$n';

  @override
  String get name => n == 3 ? "3×3 Rubik's Cube" : '$n×$n Cube';
}

/// A Pyraminx: [order] 3 is the classic one, 4 the Master Pyraminx.
final class Pyraminx extends PuzzleKind {
  const Pyraminx([this.order = 3]) : assert(order >= 2);

  final int order;

  @override
  String get id => 'pyraminx-$order';

  @override
  String get shortName => order == 3 ? 'Pyraminx' : 'Master Pyraminx';
}

enum MinxVariant { kilo, mega }

/// A dodecahedral puzzle (Kilominx or Megaminx).
final class Minx extends PuzzleKind {
  const Minx(this.variant);

  final MinxVariant variant;

  @override
  String get id => '${variant.name}minx';

  @override
  String get shortName => switch (variant) {
    MinxVariant.kilo => 'Kilominx',
    MinxVariant.mega => 'Megaminx',
  };
}

final class Skewb extends PuzzleKind {
  const Skewb();

  @override
  String get id => 'skewb';

  @override
  String get shortName => 'Skewb';
}
