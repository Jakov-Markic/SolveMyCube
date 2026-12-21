import 'dart:math';

import 'package:cube_core/cube_core.dart';
import 'package:test/test.dart';

const _solved3 = 'UUUUUUUUURRRRRRRRRFFFFFFFFFDDDDDDDDDLLLLLLLLLBBBBBBBBB';

String randomScramble(Random rng, {int length = 25}) {
  const faces = ['U', 'D', 'F', 'B', 'R', 'L'];
  const suffixes = ['', "'", '2'];
  return List.generate(
    length,
    (_) => '${faces[rng.nextInt(6)]}${suffixes[rng.nextInt(3)]}',
  ).join(' ');
}

void main() {
  group('facelet string', () {
    test('solved cube', () {
      expect(CubeState.solved().toFaceletString(), _solved3);
    });

    test('R from solved matches the standard Kociemba string', () {
      expect(
        CubeState.solved().applyAlgorithm('R').toFaceletString(),
        'UUFUUFUUFRRRRRRRRRFFDFFDFFDDDBDDBDDBLLLLLLLLLUBBUBBUBB',
      );
    });

    test('U from solved matches the standard Kociemba string', () {
      expect(
        CubeState.solved().applyAlgorithm('U').toFaceletString(),
        'UUUUUUUUUBBBRRRRRRRRRFFFFFFDDDDDDDDDFFFLLLLLLLLLBBBBBB',
      );
    });

    test('round-trips for random scrambles', () {
      final rng = Random(1);
      for (var i = 0; i < 200; i++) {
        final state = CubeState.solved().applyAlgorithm(randomScramble(rng));
        expect(CubeState.fromFaceletString(state.toFaceletString()), state);
        expect(CubeState.fromGrid(state.toGrid()), state);
      }
    });

    test('rejects a string of the wrong length or with bad letters', () {
      expect(() => CubeState.fromFaceletString('UUU'), throwsFormatException);
      expect(
        () => CubeState.fromFaceletString(_solved3.replaceFirst('U', 'X')),
        throwsFormatException,
      );
    });
  });

  group('moves', () {
    final allTokens = [
      for (final base in [
        'U', 'D', 'F', 'B', 'R', 'L', 'u', 'd', 'f', 'b', 'r', 'l', //
        'Uw', 'Rw', 'M', 'E', 'S', 'x', 'y', 'z',
      ])
        for (final suffix in ['', "'", '2']) '$base$suffix',
    ];

    test('every move undone by its inverse, on 2×2 to 7×7', () {
      for (var size = 2; size <= 7; size++) {
        final start = CubeState.solved(size).applyAlgorithm("R U F' D2 L B'");
        for (final token in allTokens) {
          if (size == 2 && ('MESudfbrl'.contains(token[0]) || token.contains('w'))) continue;
          final move = Move.parse(token);
          expect(start.apply(move).apply(move.inverse), start, reason: token);
        }
      }
    });

    test('four quarter turns are the identity', () {
      final start = CubeState.solved().applyAlgorithm("F2 L' U B");
      for (final token in ['U', 'R', 'F', 'D', 'L', 'B', 'M', 'x', 'y', 'z']) {
        expect(start.applyAlgorithm('$token $token $token $token'), start);
      }
    });

    test("(R U R' U') x6 is the identity", () {
      final sexy = List.filled(6, "R U R' U'").join(' ');
      expect(CubeState.solved().applyAlgorithm(sexy), CubeState.solved());
    });

    test('wide and slice moves decompose into face turns and rotations', () {
      final s = CubeState.solved().applyAlgorithm("R2 F' U");
      expect(s.applyAlgorithm('r'), s.applyAlgorithm("L x"));
      expect(s.applyAlgorithm('M'), s.applyAlgorithm("R L' x'"));
      expect(s.applyAlgorithm('E'), s.applyAlgorithm("U D' y'"));
      expect(s.applyAlgorithm('S'), s.applyAlgorithm("F' B z"));
      expect(s.applyAlgorithm('u'), s.applyAlgorithm('D y'));
    });

    test('rotations keep a solved cube solved', () {
      expect(CubeState.solved().applyAlgorithm('x y2 z\'').isSolved, isTrue);
      expect(CubeState.solved().applyAlgorithm('R').isSolved, isFalse);
    });

    test('rejects unknown tokens', () {
      for (final bad in ['Q', 'R3', 'Mw', 'xw', "R''"]) {
        expect(() => Move.parse(bad), throwsFormatException, reason: bad);
      }
    });
  });

  group('simplifyAlgorithm', () {
    test('merges and cancels like the legacy optimizer', () {
      expect(simplifyAlgorithm(''), '');
      expect(simplifyAlgorithm('U U U'), "U'");
      expect(simplifyAlgorithm("U U'"), '');
      expect(simplifyAlgorithm('U2 U2'), '');
      expect(simplifyAlgorithm("R L R'"), 'L');
      expect(simplifyAlgorithm("R F R'"), "R F R'");
    });

    test('never changes what an algorithm does', () {
      final rng = Random(5);
      for (var i = 0; i < 300; i++) {
        final alg = randomScramble(rng, length: 30);
        expect(
          CubeState.solved().applyAlgorithm(simplifyAlgorithm(alg)),
          CubeState.solved().applyAlgorithm(alg),
        );
      }
    });
  });
}
