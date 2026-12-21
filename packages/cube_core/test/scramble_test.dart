import 'dart:math';

import 'package:cube_core/cube_core.dart';
import 'package:test/test.dart';

void main() {
  test('20 valid moves, no face repeated, no 3 on one axis', () {
    final random = Random(7);
    for (var i = 0; i < 200; i++) {
      final scramble = generateScramble(random);
      final moves = parseAlgorithm(scramble);
      expect(moves.length, 20);
      for (var k = 1; k < moves.length; k++) {
        expect(moves[k].token[0], isNot(moves[k - 1].token[0]));
        if (k > 1) {
          final axes = {for (final m in moves.sublist(k - 2, k + 1)) m.axis};
          final sameAxis = axes.map((a) => (a.$1.abs(), a.$2.abs(), a.$3.abs()));
          expect(sameAxis.toSet().length, greaterThan(1));
        }
      }
    }
  });
}
