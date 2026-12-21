import 'package:cube_core/cube_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:solve_my_cube/features/solve/application/solve_service.dart';

void main() {
  const service = SolveService(timeout: Duration(seconds: 10));

  test('returns replay-verified moves and CFOP stages', () async {
    const scramble = "R U R' U' F2 L D' B";
    final state = CubeState.solved().applyAlgorithm(scramble);

    final outcome = await service.solve(state, 'cfop');

    expect(outcome, isA<SolveSuccess>());
    final success = outcome as SolveSuccess;
    expect(state.applyAlgorithm(success.moves.join(' ')).isSolved, isTrue);
    expect(success.stages.map((s) => s.name), containsAll(['F2L', 'PLL']));
    expect(success.stages.last.end, success.moves.length);
  });

  test('an already-solved cube gives an empty move list', () async {
    final outcome = await service.solve(CubeState.solved(), 'CFOP');

    expect(outcome, isA<SolveSuccess>());
    expect((outcome as SolveSuccess).moves, isEmpty);
  });

  test('an impossible cube (one twisted corner) is a failure with a reason', () async {
    final outcome = await service.solve(_twistedCorner(), 'cfop');

    expect(outcome, isA<SolveFailure>());
    final failure = outcome as SolveFailure;
    expect(failure.validation?.errors.first.type, ValidationErrorType.cornerTwist);
    expect(failure.message, contains('twisted'));
  });

  test('a solver that never finishes times out and is reported', () async {
    const fast = SolveService(
      timeout: Duration(milliseconds: 300),
      solvers: {'stuck': _StuckSolver()},
    );

    final outcome = await fast.solve(CubeState.solved().applyAlgorithm('R'), 'stuck');

    expect(outcome, isA<SolveFailure>());
    expect((outcome as SolveFailure).reason, SolveFailureReason.timeout);
  });
}

/// Twists the U-F-R corner in place, which no sequence of moves can do.
CubeState _twistedCorner() {
  final g = CubeGeometry.of(3);
  final f = [...CubeState.solved().facelets];
  final u = g.index(Face.U, 2, 2);
  final r = g.index(Face.R, 0, 0);
  final front = g.index(Face.F, 0, 2);
  final saved = f[u];
  f[u] = f[r];
  f[r] = f[front];
  f[front] = saved;
  return CubeState.fromFacelets(f);
}

class _StuckSolver implements Solver {
  const _StuckSolver();

  @override
  String get id => 'stuck';

  @override
  SolveResult solve(CubeState state) {
    while (true) {}
  }
}
