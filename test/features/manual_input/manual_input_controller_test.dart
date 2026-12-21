import 'package:cube_core/cube_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:solve_my_cube/features/manual_input/application/manual_input_controller.dart';
import 'package:solve_my_cube/features/scan/application/scan_session.dart';

void main() {
  test('3D and 2D edit the same session', () {
    final c = ManualInputController()..selectPaint(Face.R);
    c.paint(5);
    c.setMode(PaintMode.twoD);
    expect(c.session.facelets[5], Face.R);
    expect(c.lastPainted, 5);
    expect(c.solveLabel, '53 stickers left');
  });

  test('a valid full cube can be solved; an invalid one names the issue', () {
    final valid = ManualInputController(
      session: ScanSession.fromState(CubeState.solved().applyAlgorithm('R U')),
    );
    expect(valid.canSolve, isTrue);
    expect(valid.solveLabel, 'Solve');

    final g = CubeGeometry.of(3);
    final f = [...CubeState.solved().facelets];
    final (a, b) = (g.index(Face.U, 2, 1), g.index(Face.F, 0, 1));
    final t = f[a];
    f[a] = f[b];
    f[b] = t; // one flipped edge
    final invalid = ManualInputController(
      session: ScanSession.fromState(CubeState.fromFacelets(f)),
    );
    expect(invalid.canSolve, isFalse);
    expect(invalid.solveLabel, contains('flipped'));
    expect(invalid.invalidFacelets, isNotEmpty);
  });
}
