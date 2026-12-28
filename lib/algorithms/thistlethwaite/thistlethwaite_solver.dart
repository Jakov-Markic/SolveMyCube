import 'package:cube_core/cube_core.dart';

import '../search/cubie_cube.dart';
import '../search/staged_moves.dart';
import 'thistlethwaite_tables.dart';

/// Thistlethwaite's four-phase algorithm. Each phase is solved in its
/// fewest moves (exact tables), giving about 30–35 moves in total. Slower to
/// read than Kociemba's but shows how a cube is solved by shrinking the set
/// of turns it needs.
class ThistlethwaiteSolver implements Solver {
  const ThistlethwaiteSolver();

  static const List<String> stageNames = [
    'Orient edges',
    'Orient corners',
    'Half-turn group',
    'Finish',
  ];

  @override
  String get id => 'thistlethwaite';

  @override
  SolveResult solve(CubeState state) => solveCubie(CubieCube.fromCubeState(state));

  SolveResult solveCubie(CubieCube start) {
    final t = ThistlethwaiteTables.instance;
    var cube = start;
    final stages = <(String, List<String>)>[];
    for (var phase = 0; phase < 4; phase++) {
      final moves = <String>[];
      var d = t.distance(phase, cube);
      if (d < 0) throw StateError('Unsolvable cube');
      while (d > 0) {
        final step = _nextMove(t, phase, cube, d);
        cube = cube.turn(step);
        moves.add(faceTurnTokens[step]);
        d--;
      }
      stages.add((stageNames[phase], moves));
    }
    if (!cube.isSolved) throw StateError('Unsolvable cube');
    return stagedResult(id, stages);
  }

  static int _nextMove(ThistlethwaiteTables t, int phase, CubieCube cube, int d) {
    for (final m in ThistlethwaiteTables.phaseMoves[phase]) {
      if (t.distance(phase, cube.turn(m)) == d - 1) return m;
    }
    throw StateError('Unsolvable cube'); // exact tables always have a step
  }
}
