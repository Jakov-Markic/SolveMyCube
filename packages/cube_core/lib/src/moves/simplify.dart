/// Merges and cancels redundant turns in a space-separated algorithm:
/// `U U U` → `U'`, `U U'` → nothing, and turns of one face merge across
/// turns of the opposite face (`R L R'` → `L`), which commute with them.
/// Tokens are kept as written otherwise; rotations never merge across
/// other moves.
String simplifyAlgorithm(String algorithm) {
  final stack = <_Turn>[];
  for (final token in algorithm.trim().split(RegExp(r'\s+'))) {
    if (token.isEmpty) continue;
    final current = _Turn.parse(token);
    var merged = false;
    for (var i = stack.length - 1; i >= 0; i--) {
      if (stack[i].base == current.base) {
        stack[i].turns = (stack[i].turns + current.turns) % 4;
        if (stack[i].turns == 0) stack.removeAt(i);
        merged = true;
        break;
      }
      if (!_commute(stack[i].base, current.base)) break;
    }
    if (!merged) stack.add(current);
  }
  return stack.map((turn) => turn.toString()).join(' ');
}

class _Turn {
  _Turn(this.base, this.turns);

  factory _Turn.parse(String token) {
    if (token.endsWith("2'")) {
      return _Turn(token.substring(0, token.length - 2), 2);
    }
    if (token.endsWith("'")) {
      return _Turn(token.substring(0, token.length - 1), 3);
    }
    if (token.endsWith('2')) {
      return _Turn(token.substring(0, token.length - 1), 2);
    }
    return _Turn(token, 1);
  }

  final String base;
  int turns; // 1 = clockwise, 2 = half, 3 = counter-clockwise

  @override
  String toString() => switch (turns) {
    1 => base,
    2 => '${base}2',
    _ => "$base'",
  };
}

// dart format off
const Map<String, String> _oppositeFace = {
  'U': 'D', 'D': 'U', 'R': 'L', 'L': 'R', 'F': 'B', 'B': 'F',
};
// dart format on

bool _commute(String a, String b) => _oppositeFace[a.toUpperCase()] == b.toUpperCase();
