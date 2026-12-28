import 'dart:math';

import 'package:cube_core/cube_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:solve_my_cube/algorithms/kociemba/kociemba_solver.dart';
import 'package:solve_my_cube/algorithms/methods/cfop_solver.dart';
import 'package:solve_my_cube/algorithms/methods/last_layer.dart';
import 'package:solve_my_cube/algorithms/methods/zz_solver.dart';
import 'package:solve_my_cube/algorithms/search/coordinates.dart';
import 'package:solve_my_cube/algorithms/search/cubie_cube.dart';
import 'package:solve_my_cube/algorithms/search/tables.dart';
import 'package:solve_my_cube/algorithms/thistlethwaite/thistlethwaite_solver.dart';

void main() {
  group('CubieCube', () {
    test('face turns match the CubeState move engine on random sequences', () {
      final random = Random(1);
      for (var i = 0; i < 200; i++) {
        final moves = [for (var k = 0; k < 20; k++) random.nextInt(18)];
        var cubie = CubieCube.solved();
        for (final m in moves) {
          cubie = cubie.turn(m);
        }
        final state = CubeState.solved().applyAlgorithm(
          moves.map((m) => faceTurnTokens[m]).join(' '),
        );
        final read = CubieCube.fromCubeState(state);
        expect(read.cp, cubie.cp);
        expect(read.co, cubie.co);
        expect(read.ep, cubie.ep);
        expect(read.eo, cubie.eo);
      }
    });

    test('reads a cube held in another orientation by its centres', () {
      final state = CubeState.solved().applyAlgorithm("x y R U R'");
      final cube = CubieCube.fromCubeState(state);
      expect(cube.isSolved, isFalse);
      final result = const KociembaSolver().solve(state);
      expect(state.applyAlgorithm(result.algorithm).isSolved, isTrue);
    });
  });

  group('coordinates', () {
    test('permutation and combination ranks round-trip', () {
      for (var r = 0; r < 40320; r += 97) {
        expect(permRank(permUnrank(r, 8)), r);
      }
      for (var r = 0; r < 495; r++) {
        expect(combinationRank(combinationUnrank(r, 12, 4)), r);
      }
    });

    test('distance tables pack to 4 bits and back', () {
      final table = buildDistanceTable(13, 1, [0], (s, m) => (s + 1) % 12);
      expect(table.last, -1); // state 12 is unreachable
      final packed = packDistances(table);
      expect(packed.length, 7);
      expect(unpackDistances(packed, 13), table);
    });
  });

  group('last-layer algorithms', () {
    test('every algorithm keeps the first two layers solved', () {
      for (final alg in [...ollAlgs, ...pllAlgs]) {
        expect(f2lSolved(alg.effect), isTrue, reason: alg.name);
      }
    });

    test('all 216 orientation patterns are one OLL algorithm away', () {
      for (var co = 0; co < 27; co++) {
        for (var eo = 0; eo < 8; eo++) {
          final cube = CubieCube.solved();
          final cos = [co % 3, co ~/ 3 % 3, co ~/ 9];
          cube.co.setAll(0, [...cos, (6 - cos.reduce((a, b) => a + b)) % 3]);
          final eos = [eo & 1, eo >> 1 & 1, eo >> 2 & 1];
          cube.eo.setAll(0, [...eos, eos.reduce((a, b) => a + b) % 2]);
          final steps = solveWithAlgs(cube, ollAlgs, lastLayerOriented);
          expect(steps, isNotNull);
          expect(steps!.length, lessThanOrEqualTo(1), reason: 'co ${cube.co} eo ${cube.eo}');
        }
      }
    });

    test('all 288 last-layer permutations are one PLL algorithm away', () {
      var cases = 0;
      for (var c = 0; c < 24; c++) {
        for (var e = 0; e < 24; e++) {
          final cube = CubieCube.solved();
          cube.cp.setAll(0, permUnrank(c, 4));
          cube.ep.setAll(0, permUnrank(e, 4));
          if ((_parity(cube.cp) + _parity(cube.ep)).isOdd) continue;
          cases++;
          final steps = solveWithAlgs(cube, pllAlgs, (x) => solvingAuf(x) >= 0);
          expect(steps, isNotNull);
          expect(steps!.length, lessThanOrEqualTo(1));
        }
      }
      expect(cases, 288);
    });
  });

  // Replays every solver's answer on a fresh cube. 1,000 scrambles per
  // solver run in `dart run tool/solver_tables.dart --solves 1000`.
  for (final (solver, maxAverage) in <(Solver, double)>[
    (const KociembaSolver(), 21.5),
    (const ThistlethwaiteSolver(), 34),
    (const ZzSolver(), 55),
    (const CfopSolver(), 62),
  ]) {
    test('${solver.id} solves 100 seeded scrambles (average under $maxAverage moves)', () {
      final random = Random(42);
      var total = 0;
      for (var i = 0; i < 100; i++) {
        final state = CubeState.solved().applyAlgorithm(generateScramble(random, length: 25));
        final result = solver.solve(state);
        expect(state.applyAlgorithm(result.algorithm).isSolved, isTrue, reason: 'scramble $i');
        expect(result.stages.first.start, 0);
        expect(result.stages.last.end, result.moves.length);
        for (var k = 1; k < result.stages.length; k++) {
          expect(result.stages[k].start, result.stages[k - 1].end);
        }
        total += result.moves.length;
      }
      expect(total / 100, lessThan(maxAverage));
    });

    test('${solver.id} returns no moves for a solved cube', () {
      final result = solver.solve(CubeState.solved());
      expect(result.moves, isEmpty);
      expect(result.solverId, solver.id);
    });
  }
}

int _parity(List<int> p) {
  var n = 0;
  for (var i = 0; i < 4; i++) {
    for (var j = i + 1; j < 4; j++) {
      if (p[j] < p[i]) n++;
    }
  }
  return n;
}
