import 'dart:math';

import 'package:cube_core/cube_core.dart';
import 'package:test/test.dart';

import 'cube_state_test.dart' show randomScramble;

const validator = CubeValidator();
final geometry = CubeGeometry.of(3);

int idx(Face face, int row, int col) => geometry.index(face, row, col);

/// Returns [state] with the given facelets set to new colours.
CubeState edit(CubeState state, Map<int, Face> changes) {
  final facelets = [...state.facelets];
  changes.forEach((i, face) => facelets[i] = face);
  return CubeState.fromFacelets(facelets);
}

/// Returns [state] with the stickers at [a] and [b] swapped.
CubeState swap(CubeState state, int a, int b) =>
    edit(state, {a: state.facelets[b], b: state.facelets[a]});

List<ValidationErrorType> errorTypes(CubeState state) =>
    validator.validate(state).errors.map((e) => e.type).toList();

void main() {
  // Facelets of the UFR corner (U, R, F stickers) and the UF edge (U, F).
  final ufrU = idx(Face.U, 2, 2);
  final ufrR = idx(Face.R, 0, 0);
  final ufrF = idx(Face.F, 0, 2);
  final ufU = idx(Face.U, 2, 1);
  final ufF = idx(Face.F, 0, 1);

  test('solved cube is valid', () {
    expect(validator.validate(CubeState.solved()).isValid, isTrue);
  });

  test('500 random scrambles, with whole-cube rotations, are valid', () {
    final rng = Random(9);
    for (var i = 0; i < 500; i++) {
      final scramble = '${randomScramble(rng)} x y2 z';
      final state = CubeState.solved().applyAlgorithm(scramble);
      expect(validator.validate(state).errors, isEmpty, reason: scramble);
    }
  });

  test('duplicate centres', () {
    final state = edit(CubeState.solved(), {idx(Face.F, 1, 1): Face.U});
    expect(errorTypes(state), [ValidationErrorType.duplicateCentres]);
  });

  test('wrong colour count names the colour and the extra stickers', () {
    final state = edit(CubeState.solved(), {idx(Face.F, 0, 0): Face.U});
    final errors = validator.validate(state).errors;
    expect(errors.map((e) => e.type).toSet(), {ValidationErrorType.wrongColourCount});
    expect(errors.map((e) => e.colour).toSet(), {Face.U, Face.F});
    expect(errors.firstWhere((e) => e.colour == Face.U).facelets, contains(idx(Face.F, 0, 0)));
  });

  test('impossible piece (same colour twice on a corner)', () {
    // Swap the U sticker of UFR with the F sticker of DFL: UFR becomes F/R/F.
    final state = swap(CubeState.solved(), ufrU, idx(Face.F, 2, 0));
    final errors = validator.validate(state).errors;
    expect(errors.first.type, ValidationErrorType.impossiblePiece);
    expect(errors.first.facelets, containsAll([ufrU, ufrR, ufrF]));
  });

  test('duplicate piece', () {
    // UFR shows U/F/L (a copy of UFL) and DFL shows D/F/R (a copy of DFR).
    final state = edit(CubeState.solved(), {ufrR: Face.L, idx(Face.L, 2, 2): Face.R});
    expect(errorTypes(state), contains(ValidationErrorType.duplicatePiece));
  });

  test('one twisted corner', () {
    final s = CubeState.solved().applyAlgorithm("R U2 F'");
    final state = edit(s, {ufrU: s.facelets[ufrF], ufrR: s.facelets[ufrU], ufrF: s.facelets[ufrR]});
    expect(errorTypes(state), [ValidationErrorType.cornerTwist]);
  });

  test('one flipped edge', () {
    final state = swap(CubeState.solved().applyAlgorithm('L D2'), ufU, ufF);
    expect(errorTypes(state), [ValidationErrorType.edgeFlip]);
  });

  test('two swapped edges (parity)', () {
    // Swap the UF and UR edges as whole pieces.
    var state = swap(CubeState.solved(), ufU, idx(Face.U, 1, 2));
    state = swap(state, ufF, idx(Face.R, 0, 1));
    expect(errorTypes(state), [ValidationErrorType.permutationParity]);
  });
}
