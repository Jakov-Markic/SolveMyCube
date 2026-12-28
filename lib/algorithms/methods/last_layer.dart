import 'package:cube_core/cube_core.dart';

import '../search/cubie_cube.dart';

/// Last-layer algorithm sets used by the human methods. Each algorithm is a
/// sequence speedcubers learn; it keeps the first two layers solved. The
/// sets are checked by tests: every OLL and PLL case must be reachable.

/// A named algorithm and its effect on a cube.
class LastLayerAlg {
  LastLayerAlg(this.name, this.moves)
    : effect = CubieCube.fromCubeState(CubeState.solved().applyAlgorithm(moves));

  final String name;
  final String moves;

  /// What the algorithm does to a solved cube, as pieces.
  final CubieCube effect;
}

/// Turns of the U layer used to line a case up: none, U, U2, U'.
const List<String> aufTokens = ['', 'U', 'U2', "U'"];
final List<CubieCube?> _aufEffects = [null, for (final t in aufTokens.skip(1)) _effect(t)];

CubieCube _effect(String moves) =>
    CubieCube.fromCubeState(CubeState.solved().applyAlgorithm(moves));

CubieCube _withAuf(CubieCube c, int auf) => auf == 0 ? c : c.multiply(_aufEffects[auf]!);

bool f2lSolved(CubieCube c) {
  for (var i = 4; i < cornerCount; i++) {
    if (c.cp[i] != i || c.co[i] != 0) return false;
  }
  for (var i = 4; i < edgeCount; i++) {
    if (c.ep[i] != i || c.eo[i] != 0) return false;
  }
  return true;
}

bool lastLayerOriented(CubieCube c) {
  for (var i = 0; i < 4; i++) {
    if (c.co[i] != 0 || c.eo[i] != 0) return false;
  }
  return f2lSolved(c);
}

/// Index of the U turn (0–3) that solves [c], or -1.
int solvingAuf(CubieCube c) {
  for (var auf = 0; auf < 4; auf++) {
    if (_withAuf(c, auf).isSolved) return auf;
  }
  return -1;
}

/// One step of the last layer: an optional U turn, then an algorithm.
class LastLayerStep {
  const LastLayerStep(this.auf, this.alg);

  final int auf;
  final LastLayerAlg alg;

  List<String> get tokens => [if (auf != 0) aufTokens[auf], ...alg.moves.split(' ')];
}

/// Finds the fewest algorithms from [set] (with U turns before each) that
/// make [done] true: one algorithm when the set has the case, otherwise
/// two (as in "2-look" methods). Returns null if two are not enough.
List<LastLayerStep>? solveWithAlgs(
  CubieCube cube,
  List<LastLayerAlg> set,
  bool Function(CubieCube) done,
) {
  if (done(cube)) return const [];
  for (var auf = 0; auf < 4; auf++) {
    final lined = _withAuf(cube, auf);
    for (final alg in set) {
      if (done(lined.multiply(alg.effect))) return [LastLayerStep(auf, alg)];
    }
  }
  for (var auf = 0; auf < 4; auf++) {
    final lined = _withAuf(cube, auf);
    for (final first in set) {
      final mid = lined.multiply(first.effect);
      for (var auf2 = 0; auf2 < 4; auf2++) {
        final lined2 = _withAuf(mid, auf2);
        for (final second in set) {
          if (done(lined2.multiply(second.effect))) {
            return [LastLayerStep(auf, first), LastLayerStep(auf2, second)];
          }
        }
      }
    }
  }
  return null;
}

/// The 57 OLL cases (orient the last layer).
final List<LastLayerAlg> ollAlgs = [
  for (final (i, moves) in const [
    "R U2 R2 F R F' U2 R' F R F'",
    "F R U R' U' F' f R U R' U' f'",
    "f R U R' U' f' U' F R U R' U' F'",
    "f R U R' U' f' U F R U R' U' F'",
    "l' U2 L U L' U l",
    "r U2 R' U' R U' r'",
    "r U R' U R U2 r'",
    "l' U' L U' L' U2 l",
    "R U R' U' R' F R2 U R' U' F'",
    "R U R' U R' F R F' R U2 R'",
    "r U R' U R' F R F' R U2 r'",
    "M' R' U' R U' R' U2 R U' R r'",
    "F U R U' R2 F' R U R U' R'",
    "R' F R U R' F' R F U' F'",
    "l' U' l L' U' L U l' U l",
    "r U r' R U R' U' r U' r'",
    "F R' F' R2 r' U R U' R' U' M'",
    "r U R' U R U2 r2 U' R U' R' U2 r",
    "r' R U R U R' U' M' R' F R F'",
    "r U R' U' M2 U R U' R' U' M'",
    "R U2 R' U' R U R' U' R U' R'",
    "R U2 R2 U' R2 U' R2 U2 R",
    "R2 D' R U2 R' D R U2 R",
    "r U R' U' r' F R F'",
    "F' r U R' U' r' F R",
    "R U2 R' U' R U' R'",
    "R U R' U R U2 R'",
    "r U R' U' r' R U R U' R'",
    "R U R' U' R U' R' F' U' F R U R'",
    "F R' F R2 U' R' U' R U R' F2",
    "R' U' F U R U' R' F' R",
    "L U F' U' L' U L F L'",
    "R U R' U' R' F R F'",
    "R U R2 U' R' F R U R U' F'",
    "R U2 R2 F R F' R U2 R'",
    "L' U' L U' L' U L U L F' L' F",
    "F R' F' R U R U' R'",
    "R U R' U R U' R' U' R' F R F'",
    "L F' L' U' L U F U' L'",
    "R' F R U R' U' F' U R",
    "R U R' U R U2 R' F R U R' U' F'",
    "R' U' R U' R' U2 R F R U R' U' F'",
    "F' U' L' U L F",
    "F U R U' R' F'",
    "F R U R' U' F'",
    "R' U' R' F R F' U R",
    "R' U' R' F R F' R' F R F' U R",
    "F R U R' U' R U R' U' F'",
    "r U' r2 U r2 U r2 U' r",
    "r' U r2 U' r2 U' r2 U r'",
    "F U R U' R' U R U' R' F'",
    "R U R' U R U' B U' B' R'",
    "l' U2 L U L' U' L U L' U l",
    "r U2 R' U' R U R' U' R U' r'",
    "R' F R U R U' R2 F' R2 U' R' U R U R'",
    "r' U' r U' R' U R U' R' U R r' U r",
    "R U R' U' M' U R U' r'",
  ].indexed)
    LastLayerAlg('OLL ${i + 1}', moves),
];

/// The 21 PLL cases (permute the last layer).
final List<LastLayerAlg> pllAlgs = [
  for (final (name, moves) in const [
    ('Aa', "x R' U R' D2 R U' R' D2 R2 x'"),
    ('Ab', "x R2 D2 R U R' D2 R U' R x'"),
    ('E', "x' R U' R' D R U R' D' R U R' D R U' R' D' x"),
    ('F', "R' U' F' R U R' U' R' F R2 U' R' U' R U R' U R"),
    ('Ga', "R2 U R' U R' U' R U' R2 U' D R' U R D'"),
    ('Gb', "R' U' R U D' R2 U R' U R U' R U' R2 D"),
    ('Gc', "R2 U' R U' R U R' U R2 U D' R U' R' D"),
    ('Gd', "R U R' U' D R2 U' R U' R' U R' U R2 D'"),
    ('H', 'M2 U M2 U2 M2 U M2'),
    ('Ja', "L' U' L F L' U' L U L F' L2 U L"),
    ('Jb', "R U R' F' R U R' U' R' F R2 U' R'"),
    ('Na', "R U R' U R U R' F' R U R' U' R' F R2 U' R' U2 R U' R'"),
    ('Nb', "R' U R U' R' F' U' F R U R' F R' F' R U' R"),
    ('Ra', "R U' R' U' R U R D R' U' R D' R' U2 R'"),
    ('Rb', "R2 F R U R U' R' F' R U2 R' U2 R"),
    ('T', "R U R' U' R' F R2 U' R' U' R U R' F'"),
    ('Ua', "R U' R U R U R U' R' U' R2"),
    ('Ub', "R2 U R U R' U' R' U' R' U R'"),
    ('V', "R' U R' U' B' R' B2 U' B' U B' R B R"),
    ('Y', "F R U' R' U' R U R' F' R U R' U' R' F R F'"),
    ('Z', "M' U M2 U M2 U M' U2 M2"),
  ])
    LastLayerAlg('PLL $name', moves),
];

/// Solves the last layer with OLL then PLL. Returns the two stages.
List<(String, List<String>)> solveLastLayer(CubieCube cube) {
  final oll = solveWithAlgs(cube, ollAlgs, lastLayerOriented);
  if (oll == null) throw StateError('No OLL found');
  var c = cube;
  for (final step in oll) {
    c = _withAuf(c, step.auf).multiply(step.alg.effect);
  }
  final pll = solveWithAlgs(c, pllAlgs, (x) => solvingAuf(x) >= 0);
  if (pll == null) throw StateError('No PLL found');
  for (final step in pll) {
    c = _withAuf(c, step.auf).multiply(step.alg.effect);
  }
  final finalAuf = solvingAuf(c);
  return [
    (_stageName('OLL', oll), [for (final s in oll) ...s.tokens]),
    (
      _stageName('PLL', pll),
      [for (final s in pll) ...s.tokens, if (finalAuf > 0) aufTokens[finalAuf]],
    ),
  ];
}

String _stageName(String stage, List<LastLayerStep> steps) {
  if (steps.isEmpty) return stage;
  return steps.map((s) => s.alg.name).join(' + ');
}
