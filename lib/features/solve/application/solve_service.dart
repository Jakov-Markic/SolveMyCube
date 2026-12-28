import 'dart:async';
import 'dart:isolate';

import 'package:cube_core/cube_core.dart';

import '../../../algorithms/cfop/beginner_solver.dart';
import '../../../algorithms/kociemba/kociemba_solver.dart';
import '../../../algorithms/methods/cfop_solver.dart';
import '../../../algorithms/methods/zz_solver.dart';
import '../../../algorithms/thistlethwaite/thistlethwaite_solver.dart';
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
///
/// Solvers run in one long-lived worker isolate, so lookup tables that a
/// solver builds on first use (Kociemba, Thistlethwaite, CFOP, ZZ) are built
/// once per app run, not once per solve. A solve that times out kills the
/// worker; the next solve starts a fresh one.
class SolveService {
  const SolveService({this.timeout = const Duration(seconds: 20), this.solvers = defaultSolvers});

  final Duration timeout;

  /// Solvers by id. Each is sent to the worker isolate, so it must not hold
  /// unsendable state.
  final Map<String, Solver> solvers;

  static const Map<String, Solver> defaultSolvers = {
    'beginner': BeginnerSolver(),
    'cfop': CfopSolver(),
    'zz': ZzSolver(),
    'kociemba': KociembaSolver(),
    'thistlethwaite': ThistlethwaiteSolver(),
  };

  /// Solves [state] with the solver [solverId] (unknown ids use CFOP).
  Future<SolveOutcome> solve(CubeState state, String solverId) async {
    final validation = const CubeValidator().validate(state);
    if (!validation.isValid) {
      return SolveFailure(solverId, SolveFailureReason.invalidCube, validation: validation);
    }

    final solver = solvers[solverId.toLowerCase()] ?? const CfopSolver();
    final SolveResult result;
    try {
      result = await _SolverWorker.instance.run(solver, state, timeout);
    } on TimeoutException {
      return SolveFailure(solverId, SolveFailureReason.timeout);
    } on Object {
      // Any solver crash on a cube that passed validation is still reported
      // to the user as "check the stickers".
      return SolveFailure(solverId, SolveFailureReason.invalidCube);
    }

    if (!_solves(state, result.moves)) {
      return SolveFailure(solverId, SolveFailureReason.invalidCube);
    }
    return SolveSuccess(result);
  }

  /// Builds [solverId]'s tables in the worker ahead of time (about 1–2 s on
  /// a desktop CPU, more on a phone), so the first real solve is quick.
  /// Errors are ignored: a real solve reports them.
  Future<void> warmUp(String solverId) async {
    final solver = solvers[solverId.toLowerCase()];
    if (solver == null) return;
    try {
      await _SolverWorker.instance.run(solver, CubeState.solved().applyAlgorithm('R U'), timeout);
    } on Object {
      // Ignored on purpose.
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

/// The long-lived solver isolate. Jobs run one at a time, in order.
class _SolverWorker {
  _SolverWorker._();

  static final _SolverWorker instance = _SolverWorker._();

  Isolate? _isolate;
  SendPort? _jobs;
  ReceivePort? _exitPort;

  /// Completes when the current isolate dies (crash or kill).
  Completer<void> _died = Completer<void>();
  Future<void> _queue = Future.value();

  Future<SolveResult> run(Solver solver, CubeState state, Duration timeout) {
    final job = _queue.then((_) => _run(solver, state, timeout));
    _queue = job.then((_) {}, onError: (_) {});
    return job;
  }

  Future<SolveResult> _run(Solver solver, CubeState state, Duration timeout) async {
    final jobs = await _start();
    final reply = ReceivePort();
    try {
      jobs.send((reply.sendPort, solver, state));
      final message = await Future.any<Object?>([
        reply.first,
        _died.future.then((_) => null),
      ]).timeout(timeout);
      if (message is SolveResult) return message;
      if (message == null) _stop();
      throw StateError('Solver failed: $message');
    } on TimeoutException {
      _stop(); // a stuck search can't be interrupted, so drop the isolate
      rethrow;
    } finally {
      reply.close();
    }
  }

  Future<SendPort> _start() async {
    final existing = _jobs;
    if (existing != null) return existing;
    final ready = ReceivePort();
    final exitPort = ReceivePort();
    final died = Completer<void>();
    exitPort.listen((_) {
      if (!died.isCompleted) died.complete();
    });
    _exitPort = exitPort;
    _died = died;
    _isolate = await Isolate.spawn(
      _workerMain,
      ready.sendPort,
      onExit: exitPort.sendPort,
      onError: exitPort.sendPort,
      errorsAreFatal: true,
    );
    final jobs = await ready.first as SendPort;
    ready.close();
    return _jobs = jobs;
  }

  void _stop() {
    _isolate?.kill(priority: Isolate.immediate);
    _exitPort?.close();
    if (!_died.isCompleted) _died.complete();
    _isolate = null;
    _jobs = null;
    _exitPort = null;
  }
}

void _workerMain(SendPort ready) {
  final jobs = ReceivePort();
  ready.send(jobs.sendPort);
  jobs.listen((message) {
    final (SendPort reply, Solver solver, CubeState state) =
        message as (SendPort, Solver, CubeState);
    try {
      reply.send(solver.solve(state));
    } on Object catch (error) {
      reply.send('$error');
    }
  });
}
