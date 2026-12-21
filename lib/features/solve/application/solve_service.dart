import 'dart:async';
import 'dart:isolate';

import 'package:cube_core/cube_core.dart';

import '../../../algorithms/cfop/cfop_solver.dart';
import '../../../core/app_error.dart';

/// Result of [SolveService.solve]. Expected failures (invalid cube,
/// timeout) are values, never uncaught exceptions.
sealed class SolveOutcome {
  const SolveOutcome(this.solverId);

  /// Id of the solver that was asked (for example `cfop`).
  final String solverId;
}

class SolveSuccess extends SolveOutcome {
  SolveSuccess(this.result) : super(result.solverId);

  final SolveResult result;

  /// Individual moves in order; empty when the cube was already solved.
  List<String> get moves => result.moves;

  List<SolveStage> get stages => result.stages;
}

enum SolveFailureReason { invalidCube, timeout }

class SolveFailure extends SolveOutcome {
  const SolveFailure(super.solverId, this.reason, {this.validation});

  final SolveFailureReason reason;

  /// Why the cube is invalid, when validation caught it before solving.
  /// Its facelet indices are used to highlight the wrong stickers.
  final ValidationResult? validation;

  AppError get error =>
      reason == SolveFailureReason.timeout ? AppError.solveTimeout : AppError.invalidCube;

  String get message {
    final firstError = validation?.errors.firstOrNull;
    if (firstError != null) return "Couldn't solve: ${hint(firstError.type)}";
    return error.message;
  }

  /// One plain sentence per validation error type.
  static String hint(ValidationErrorType type) => switch (type) {
    ValidationErrorType.duplicateCentres => 'two centres have the same colour.',
    ValidationErrorType.wrongColourCount => 'each colour must appear exactly 9 times.',
    ValidationErrorType.impossiblePiece => "some stickers form a piece that doesn't exist.",
    ValidationErrorType.duplicatePiece => 'the same piece appears twice.',
    ValidationErrorType.cornerTwist => 'one corner is twisted. Check the corner stickers.',
    ValidationErrorType.edgeFlip => 'one edge is flipped. Check the edge stickers.',
    ValidationErrorType.permutationParity => 'two pieces are swapped. Check the stickers.',
  };
}

/// Validates a cube, runs a [Solver] off the UI isolate with a timeout, and
/// replays the answer to check it really solves the cube.
class SolveService {
  const SolveService({this.timeout = const Duration(seconds: 20), this.solvers = defaultSolvers});

  final Duration timeout;

  /// Solvers by id. Each is sent to a fresh isolate, so it must not hold
  /// unsendable state.
  final Map<String, Solver> solvers;

  static const Map<String, Solver> defaultSolvers = {'cfop': CfopSolver()};

  /// Solves [state] with the solver [solverId] (unknown ids use CFOP).
  Future<SolveOutcome> solve(CubeState state, String solverId) async {
    final validation = const CubeValidator().validate(state);
    if (!validation.isValid) {
      return SolveFailure(solverId, SolveFailureReason.invalidCube, validation: validation);
    }

    final solver = solvers[solverId.toLowerCase()] ?? const CfopSolver();
    final SolveResult result;
    try {
      result = await _runInIsolate(solver, state);
    } on TimeoutException {
      return SolveFailure(solverId, SolveFailureReason.timeout);
    } on Object {
      // Any solver crash on a cube that passed validation is still reported
      // to the user as "check the stickers"; the solver isolate is gone.
      return SolveFailure(solverId, SolveFailureReason.invalidCube);
    }

    if (!_solves(state, result.moves)) {
      return SolveFailure(solverId, SolveFailureReason.invalidCube);
    }
    return SolveSuccess(result);
  }

  /// Runs [solver] in a fresh isolate that is killed if it exceeds [timeout]
  /// (`Isolate.run` cannot be cancelled, so a stuck search would leak).
  Future<SolveResult> _runInIsolate(Solver solver, CubeState state) async {
    final port = ReceivePort();
    final isolate = await Isolate.spawn(
      _solveEntryPoint,
      (port.sendPort, solver, state),
      onError: port.sendPort,
      onExit: port.sendPort,
      errorsAreFatal: true,
    );
    try {
      final message = await port.first.timeout(timeout);
      if (message is SolveResult) return message;
      // An error list from onError, or null from onExit without a result.
      throw StateError('Solver failed: $message');
    } finally {
      isolate.kill(priority: Isolate.immediate);
      port.close();
    }
  }

  static bool _solves(CubeState state, List<String> moves) {
    try {
      return state.applyAlgorithm(moves.join(' ')).isSolved;
    } on FormatException {
      return false;
    }
  }
}

void _solveEntryPoint((SendPort, Solver, CubeState) args) {
  final (sendPort, solver, state) = args;
  sendPort.send(solver.solve(state));
}
