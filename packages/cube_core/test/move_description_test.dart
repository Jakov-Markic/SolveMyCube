import 'package:cube_core/cube_core.dart';
import 'package:test/test.dart';

void main() {
  test('every face, every modifier', () {
    // dart format off
    const faces = {
      'U': MoveTarget.up, 'D': MoveTarget.down, 'F': MoveTarget.front,
      'B': MoveTarget.back, 'R': MoveTarget.right, 'L': MoveTarget.left,
    };
    // dart format on
    faces.forEach((letter, target) {
      final plain = MoveDescription.parse(letter);
      expect(plain.target, target);
      expect(plain.direction, TurnDirection.clockwise);
      expect(plain.isWide, isFalse);
      expect(MoveDescription.parse("$letter'").direction, TurnDirection.counterClockwise);
      expect(MoveDescription.parse('${letter}2').direction, TurnDirection.half);
    });
  });

  test("R' reads as right face, counter-clockwise", () {
    final d = MoveDescription.parse("R'");
    expect(d.title, 'Right face · counter-clockwise');
    expect(d.sentence, contains('right layer 90° counter-clockwise'));
  });

  test('wide moves, slices and rotations', () {
    expect(MoveDescription.parse('r').isWide, isTrue);
    expect(MoveDescription.parse('Rw').isWide, isTrue);
    expect(MoveDescription.parse('r').title, startsWith('Right two layers'));
    expect(MoveDescription.parse('M').title, startsWith('Middle slice'));
    final x = MoveDescription.parse('x2');
    expect(x.isRotation, isTrue);
    expect(x.title, 'Whole cube · half turn');
    expect(x.sentence, contains('180°'));
  });

  test('invalid tokens throw FormatException', () {
    expect(() => MoveDescription.parse('Q'), throwsFormatException);
  });
}
