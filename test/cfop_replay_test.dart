import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:solve_my_cube/algorithms/cfop/bottom_cross.dart';
import 'package:solve_my_cube/algorithms/cfop/cfop.dart';
import 'package:solve_my_cube/algorithms/cfop/f2l.dart';
import 'package:solve_my_cube/algorithms/cfop/oll.dart';
import 'package:solve_my_cube/algorithms/cfop/pll.dart';

import 'test_helpers.dart';

/// Replay tests: the solver's *returned move string* must solve the cube when
/// applied to a fresh copy of the scramble. Checking only the solver's own
/// internal cube is not enough (that is how the OLL y-rotation bug hid).
void main() {
  const iterations = 1000;

  test('solveCfop output solves $iterations seeded random scrambles', () {
    final rng = Random(2026);
    for (var i = 0; i < iterations; i++) {
      final scramble = randomScramble(rng);
      final solution = solveCfop(cubeFromSequence(scramble).grid);

      final replay = cubeFromSequence(scramble)..executeSequence(solution);

      expect(
        replay.checkPLL(),
        isTrue,
        reason: 'iteration $i: scramble "$scramble" -> solution "$solution"',
      );
    }
  });

  test("each stage's returned string replays to the same cube state", () {
    final rng = Random(7);
    for (var i = 0; i < iterations; i++) {
      final scramble = randomScramble(rng);
      final solver = cubeFromSequence(scramble);
      final replay = cubeFromSequence(scramble);

      final stages = <(bool Function(), String Function(RubiksCube))>[
        (solver.checkBottomCross, solveBottomCross),
        (solver.checkF2L, solveF2L),
        (solver.checkOLL, solveOLL),
        (solver.checkPLL, solvePLL),
      ];
      for (final (isDone, solveStage) in stages) {
        if (!isDone()) replay.executeSequence(solveStage(solver));
      }

      expect(
        replay.grid,
        solver.grid,
        reason: 'iteration $i: replayed stage strings diverge from solver cube',
      );
      expect(replay.checkPLL(), isTrue, reason: 'iteration $i: "$scramble"');
    }
  });
}
