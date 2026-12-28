import 'dart:math';

import 'package:cube_core/cube_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:solve_my_cube/algorithms/cfop/beginner_solver.dart';

import '../test_helpers.dart';

void main() {
  const solver = BeginnerSolver();

  test('solves 300 seeded scrambles, checked by replaying on CubeState', () {
    final rng = Random(31);
    for (var i = 0; i < 300; i++) {
      final scrambled = CubeState.solved().applyAlgorithm(randomScramble(rng));

      final result = solver.solve(scrambled);

      expect(scrambled.applyAlgorithm(result.algorithm).isSolved, isTrue, reason: 'iteration $i');
    }
  });

  test('stages are contiguous, in order and cover every move', () {
    final scrambled = CubeState.solved().applyAlgorithm("R U2 F' L D B2 R' U L2 F");

    final result = solver.solve(scrambled);

    expect(result.stages.map((s) => s.name), ['Cross', 'F2L', 'OLL', 'PLL']);
    expect(result.stages.first.start, 0);
    expect(result.stages.last.end, result.moves.length);
    for (var k = 1; k < result.stages.length; k++) {
      expect(result.stages[k].start, result.stages[k - 1].end);
    }
  });

  test('a solved cube gives no moves and no stages', () {
    final result = solver.solve(CubeState.solved());

    expect(result.moves, isEmpty);
    expect(result.stages, isEmpty);
  });
}
