import 'package:cube_core/cube_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:solve_my_cube/core/cube_face.dart';
import 'package:solve_my_cube/features/scan/application/scan_session.dart';

void main() {
  test('empty session counts and completeness', () {
    final s = ScanSession.empty();
    expect(s.faceletCount, 54);
    expect(s.remaining, 54);
    expect(s.isComplete, isFalse);
    expect(s.toCubeState(), isNull);
    expect(s.validate(), isNull);
  });

  test('round-trips a scrambled state and validates it', () {
    final state = CubeState.solved().applyAlgorithm("R U R' F2 D");
    final s = ScanSession.fromState(state);
    expect(s.isComplete, isTrue);
    expect(s.toCubeState(), state);
    expect(s.validate()!.isValid, isTrue);
  });

  test('paint is immutable and tracks counts', () {
    final a = ScanSession.empty();
    final b = a.paint(0, Face.U);
    expect(a.paintedCount, 0);
    expect(b.paintedCount, 1);
    expect(b.counts[Face.U], 1);
    expect(b.colorAt(0), kFaceColors[Face.U]);
    expect(b.cleared().paintedCount, 0);
  });

  test('changing the palette keeps the cube', () {
    final s = ScanSession.fromState(CubeState.solved());
    final recoloured = s.withPalette({
      for (final f in Face.values) f: kFaceColors[f]!.withValues(alpha: 0.5),
    });
    expect(recoloured.toCubeState(), s.toCubeState());
  });

  test('camera colour grids map to faces, nulls stay unpainted', () {
    final grid = [
      for (final face in Face.values)
        [
          for (var r = 0; r < 3; r++)
            [for (var c = 0; c < 3; c++) r == 0 ? null : kFaceColors[face]],
        ],
    ];
    final s = ScanSession.fromColorGrid(grid);
    expect(s.paintedCount, 36);
    expect(s.facelets[CubeGeometry.of(3).index(Face.R, 1, 1)], Face.R);
  });
}
