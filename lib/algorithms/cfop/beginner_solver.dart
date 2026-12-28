import 'package:cube_core/cube_core.dart';

import '../../core/cube_state_adapter.dart';
import 'bottom_cross.dart';
import 'cfop.dart';
import 'f2l.dart';
import 'oll.dart';
import 'pll.dart';

/// The original layer-by-layer solver (bottom cross, corners, middle edges,
/// then the last layer), behind the `cube_core` [Solver] interface. Long
/// solutions but simple steps. Real CFOP is `methods/cfop_solver.dart`.
class BeginnerSolver implements Solver {
  const BeginnerSolver();

  @override
  String get id => 'beginner';

  @override
  SolveResult solve(CubeState state) {
    final cube = RubiksCube(colorsFromCubeState(state));
    final moves = <String>[];
    final stages = <SolveStage>[];

    void runStage(String name, bool Function() isDone, String Function(RubiksCube) solveStage) {
      if (isDone()) return;
      final stageMoves = parseAlgorithm(
        optimizeAlgorithm(solveStage(cube)),
      ).map((move) => move.token);
      final start = moves.length;
      moves.addAll(stageMoves);
      if (moves.length > start) {
        stages.add(SolveStage(name, start, moves.length));
      }
    }

    runStage('Cross', cube.checkBottomCross, solveBottomCross);
    runStage('F2L', cube.checkF2L, solveF2L);
    runStage('OLL', cube.checkOLL, solveOLL);
    runStage('PLL', cube.checkPLL, solvePLL);

    return SolveResult(solverId: id, moves: moves, stages: stages);
  }
}
