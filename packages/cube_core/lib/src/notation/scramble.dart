import 'dart:math' as math;

const List<String> _faces = ['U', 'D', 'R', 'L', 'F', 'B'];
const List<String> _suffixes = ['', "'", '2'];

/// Random-move scramble in WCA style: [length] face turns, never the same
/// face twice in a row, and never three turns on one axis in a row
/// (so `R L R` cannot happen).
String generateScramble(math.Random random, {int length = 20}) {
  final moves = <String>[];
  final faces = <int>[];
  while (moves.length < length) {
    final face = random.nextInt(6);
    final n = faces.length;
    if (n > 0 && faces[n - 1] == face) continue;
    if (n > 1 && faces[n - 1] ~/ 2 == face ~/ 2 && faces[n - 2] ~/ 2 == face ~/ 2) {
      continue;
    }
    faces.add(face);
    moves.add(_faces[face] + _suffixes[random.nextInt(3)]);
  }
  return moves.join(' ');
}
