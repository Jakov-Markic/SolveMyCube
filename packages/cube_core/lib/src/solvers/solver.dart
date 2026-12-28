import '../model/cube_state.dart';

/// A named group of consecutive moves in a solution (for example "Cross",
/// "OLL" or "Phase 1"), used to group steps in the UI.
class SolveStage {
  const SolveStage(this.name, this.start, this.end);

  final String name;

  /// Move indices `[start, end)` in [SolveResult.moves].
  final int start;
  final int end;
}

class SolveResult {
  const SolveResult({required this.solverId, required this.moves, this.stages = const []});

  final String solverId;

  /// Moves in standard notation, in order. Empty if already solved.
  final List<String> moves;

  final List<SolveStage> stages;

  String get algorithm => moves.join(' ');
}

/// A cube solver. Implementations must be pure and synchronous so callers
/// can run them in an isolate. Unsolvable input throws [StateError] or
/// [ArgumentError]; validate first with `CubeValidator` to get a reason.
abstract interface class Solver {
  /// Stable id used in settings, for example `cfop` or `kociemba`.
  String get id;

  SolveResult solve(CubeState state);
}
