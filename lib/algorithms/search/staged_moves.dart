import 'package:cube_core/cube_core.dart';

/// Joins per-stage move lists into one [SolveResult]. Turns of the same
/// face that meet at a stage boundary are merged (`R` + `R2` → `R'`, or
/// cancelled); the merged turn belongs to the earlier stage. Stages left
/// without moves are dropped.
SolveResult stagedResult(String solverId, List<(String, List<String>)> stages) {
  final moves = <(String face, int turns, int stage)>[];
  for (var s = 0; s < stages.length; s++) {
    for (final token in stages[s].$2) {
      final face = token.substring(0, 1);
      final turns = token.endsWith("'") ? 3 : (token.endsWith('2') ? 2 : 1);
      if (moves.isNotEmpty && moves.last.$1 == face) {
        final last = moves.removeLast();
        final sum = (last.$2 + turns) % 4;
        if (sum != 0) moves.add((face, sum, last.$3));
      } else {
        moves.add((face, turns, s));
      }
    }
  }
  final tokens = [
    for (final (face, turns, _) in moves)
      switch (turns) {
        1 => face,
        2 => '${face}2',
        _ => "$face'",
      },
  ];
  final result = <SolveStage>[];
  for (var s = 0; s < stages.length; s++) {
    var start = -1;
    var end = -1;
    for (var i = 0; i < moves.length; i++) {
      if (moves[i].$3 == s) {
        if (start < 0) start = i;
        end = i + 1;
      }
    }
    if (start >= 0) result.add(SolveStage(stages[s].$1, start, end));
  }
  return SolveResult(solverId: solverId, moves: tokens, stages: result);
}
