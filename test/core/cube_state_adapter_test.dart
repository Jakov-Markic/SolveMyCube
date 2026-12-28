import 'dart:math';

import 'package:cube_core/cube_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:solve_my_cube/algorithms/rubik_cube.dart';
import 'package:solve_my_cube/core/cube_state_adapter.dart';

import '../test_helpers.dart';

/// Maps each colour of [createSolvedCube] back to its home face, without
/// looking at the centres (so whole-cube rotations stay visible).
CubeState fixedLabels(List<List<List<Color>>> grid) {
  final solved = createSolvedCube();
  final faceOf = {for (final f in Face.values) solved[f.index][1][1]: f};
  return CubeState.fromGrid([
    for (final face in grid)
      [
        for (final row in face) [for (final c in row) faceOf[c]!],
      ],
  ]);
}

void main() {
  test('cube_core moves match the legacy RubiksCube move engine', () {
    const tokens = [
      'U', 'D', 'F', 'B', 'R', 'L', 'u', 'd', 'f', 'b', 'r', 'l', //
      'M', 'x', 'y', 'z',
    ];
    const suffixes = ['', "'", '2'];
    final rng = Random(4);
    for (var i = 0; i < 300; i++) {
      final alg = List.generate(
        20,
        (_) =>
            '${tokens[rng.nextInt(tokens.length)]}'
            '${suffixes[rng.nextInt(3)]}',
      ).join(' ');

      final legacy = cubeFromSequence(alg);
      final core = CubeState.solved().applyAlgorithm(alg);

      expect(fixedLabels(legacy.grid), core, reason: alg);
    }
  });

  test('colour grid round-trips through CubeState', () {
    final rng = Random(8);
    for (var i = 0; i < 100; i++) {
      final grid = cubeFromSequence(randomScramble(rng)).grid;
      final palette = {for (final f in Face.values) f: createSolvedCube()[f.index][1][1]};

      final state = cubeStateFromColors(grid);

      expect(colorsFromCubeState(state, palette: palette), grid);
    }
  });

  test('a sticker matching no centre is rejected', () {
    final grid = createSolvedCube();
    grid[Face.F.index][0][0] = Colors.purple;

    expect(() => cubeStateFromColors(grid), throwsArgumentError);
  });

  test('legacy and core agree on the solved check', () {
    final cube = RubiksCube(createSolvedCube())..executeSequence('x y');
    expect(cubeStateFromColors(cube.grid).isSolved, isTrue);
  });
}
