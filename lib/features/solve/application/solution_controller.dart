import 'dart:async';

import 'package:cube_core/cube_core.dart';
import 'package:flutter/foundation.dart';

import 'solve_service.dart';

enum SolutionStatus { loading, failed, ready }

/// Plays a solution step by step. [step] is the index of the next move to
/// do (0 = scrambled cube, `moves.length` = solved). Layer turns are
/// animated through [animator], which the page connects to its 3D view.
class SolutionController extends ChangeNotifier {
  SolutionController({
    required this.initialState,
    required this.solverId,
    this.service = const SolveService(),
  });

  final CubeState initialState;
  final String solverId;
  final SolveService service;

  /// Animates one move on the 3D view; completes when the turn ends.
  Future<void> Function(Move move)? animator;

  SolutionStatus status = SolutionStatus.loading;
  SolveFailure? failure;
  List<String> moves = const [];
  List<SolveStage> stages = const [];
  List<CubeState> _states = const [];
  int step = 0;
  bool isPlaying = false;
  bool _busy = false;
  bool _disposed = false;
  int _playRun = 0;
  final Stopwatch watch = Stopwatch();

  /// Speed button order. Playback starts at the slowest so each turn is
  /// easy to follow; the button speeds it up.
  static const List<double> speeds = [0.5, 1, 2];
  static const double defaultSpeed = 0.5;
  double speed = defaultSpeed;

  /// Pause between moves while playing, at 1× (scaled by [speed]).
  static const Duration movePause = Duration(milliseconds: 200);

  CubeState get state => _states.isEmpty ? initialState : _states[step];
  bool get isDone => status == SolutionStatus.ready && step >= moves.length;
  String? get currentMove => step < moves.length ? moves[step] : null;

  /// The stage the current move belongs to, if any.
  SolveStage? get currentStage {
    for (final stage in stages) {
      if (step >= stage.start && step < stage.end) return stage;
    }
    return null;
  }

  /// 0–1 progress of [stage] at the current step.
  double progressOf(SolveStage stage) {
    final length = stage.end - stage.start;
    if (length <= 0) return 1;
    return ((step - stage.start) / length).clamp(0.0, 1.0);
  }

  Future<void> load() async {
    final outcome = await service.solve(initialState, solverId);
    if (_disposed) return;
    switch (outcome) {
      case SolveSuccess():
        moves = outcome.moves;
        stages = outcome.stages;
        _states = _replay(initialState, moves);
        status = SolutionStatus.ready;
        watch.start();
      case SolveFailure():
        failure = outcome;
        status = SolutionStatus.failed;
    }
    notifyListeners();
  }

  Future<void> next() async {
    if (_busy || step >= moves.length) return;
    _busy = true;
    await animator?.call(Move.parse(moves[step]));
    if (_disposed) return;
    step++;
    _busy = false;
    notifyListeners();
    if (step == moves.length) {
      watch.stop();
      isPlaying = false;
      notifyListeners();
    }
  }

  Future<void> previous() async {
    if (_busy || step == 0) return;
    _busy = true;
    await animator?.call(Move.parse(moves[step - 1]).inverse);
    if (_disposed) return;
    step--;
    _busy = false;
    notifyListeners();
  }

  Future<void> togglePlay() async {
    if (isPlaying) {
      isPlaying = false;
      notifyListeners();
      return;
    }
    if (step >= moves.length) seek(0);
    isPlaying = true;
    // A pause then play during the gap between moves must not leave two
    // loops running; only the newest one continues.
    final run = ++_playRun;
    notifyListeners();
    bool stillMine() => !_disposed && isPlaying && run == _playRun;
    while (stillMine() && step < moves.length) {
      await next();
      if (!stillMine() || step >= moves.length) break;
      await Future<void>.delayed(movePause * (1 / speed));
    }
  }

  /// Jumps to [target] without animating (slider, move strip).
  void seek(int target) {
    step = target.clamp(0, moves.length);
    notifyListeners();
  }

  void cycleSpeed() {
    speed = speeds[(speeds.indexOf(speed) + 1) % speeds.length];
    notifyListeners();
  }

  static List<CubeState> _replay(CubeState start, List<String> moves) {
    final states = [start];
    for (final move in moves) {
      states.add(states.last.apply(Move.parse(move)));
    }
    return states;
  }

  @override
  void dispose() {
    _disposed = true;
    isPlaying = false;
    super.dispose();
  }
}
