/// The six faces in the app's canonical order (`Face.index` 0–5).
///
/// This order is a shared contract: cube grids are indexed `[face][row][col]`
/// with it, and settings, scans and solvers all rely on it.
enum Face {
  // dart format off
  F, R, U, B, L, D;
  // dart format on

  /// Parses a single face letter (`'U'`, `'R'`, ...).
  static Face fromLetter(String letter) => Face.values.firstWhere(
    (face) => face.name == letter,
    orElse: () => throw FormatException('Unknown face letter "$letter"'),
  );

  /// The face on the other side of the cube.
  // dart format off
  Face get opposite => switch (this) {
    Face.F => Face.B, Face.B => Face.F, Face.R => Face.L,
    Face.L => Face.R, Face.U => Face.D, Face.D => Face.U,
  };
  // dart format on
}

/// Face order used by the standard facelet string (Kociemba / cube.js).
const List<Face> kFaceletStringOrder = [Face.U, Face.R, Face.F, Face.D, Face.L, Face.B];
