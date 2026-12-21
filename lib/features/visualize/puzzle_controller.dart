import 'dart:async';

import 'package:cube_core/cube_core.dart';
import 'package:flutter/animation.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';

import 'puzzle_frame.dart';
import 'spin_physics.dart';

/// Default camera of the designs (cubes; the Pyraminx uses its own).
const double kDefaultYaw = -0.62;
const double kDefaultPitch = 0.5;

/// Quarter-turn duration at speed 1× (design budget: 220–250 ms).
const Duration kQuarterTurnDuration = Duration(milliseconds: 240);

/// Front-view reset duration (design: 300 ms ease-out).
const Duration kResetDuration = Duration(milliseconds: 300);

/// Orientation, fidget-spinner physics and layer-turn animation of one
/// puzzle view. Repaints are driven by [notifyListeners], not `setState`.
class PuzzleController extends ChangeNotifier {
  PuzzleController({required TickerProvider vsync, double friction = 1.2, Quat? home})
    : home = home ?? Quat.yawPitch(kDefaultYaw, kDefaultPitch),
      physics = SpinPhysics(friction: friction) {
    _orientation = this.home;
    _ticker = vsync.createTicker(_onTick);
  }

  /// The "Front view" orientation.
  Quat home;
  final SpinPhysics physics;
  late final Ticker _ticker;
  late Quat _orientation;
  Duration _lastTick = Duration.zero;

  _Reset? _reset;
  _Turn? _turn;

  Quat get orientation => _orientation;
  bool get isSpinning => physics.isSpinning;
  bool get isTurning => _turn != null;

  /// The turn being animated, for the painter.
  TurnPose? get turnPose => _turn?.pose;

  /// Turn speed multiplier (1×, 2× …).
  double speed = 1;

  void setOrientation(Quat q) {
    _orientation = q;
    notifyListeners();
  }

  /// Rotates by a drag of ([dx], [dy]) pixels and catches any coast.
  void drag(double dx, double dy) {
    physics.stop();
    _reset = null;
    _orientation = (SpinPhysics.dragRotation(dx, dy) * _orientation).normalized();
    notifyListeners();
  }

  /// Keeps spinning after release with velocity in pixels per second.
  void fling(double vx, double vy) {
    physics.fling(vx, vy);
    _ensureTicking();
  }

  /// A touch during a coast catches the puzzle.
  void catchSpin() {
    if (!physics.isSpinning) return;
    physics.stop();
    notifyListeners();
  }

  /// Slerps back to [home] and stops any spin.
  void resetToFront() {
    physics.stop();
    _reset = _Reset(_orientation, Duration.zero);
    _ensureTicking();
  }

  /// Animates [move] on a cube of [cubeSize]; completes when it ends.
  Future<void> animateTurn(Move move, int cubeSize) {
    _turn?.completer.complete();
    final quarters = move.turns == 2 ? 2 : 1;
    final duration = kQuarterTurnDuration * (quarters / speed);
    final turn = _Turn(TurnPose(move, cubeSize, 0), duration);
    _turn = turn;
    _ensureTicking();
    return turn.completer.future;
  }

  /// Ends a running turn immediately (for scrubbing or leaving the page).
  void cancelTurn() {
    final turn = _turn;
    if (turn == null) return;
    _turn = null;
    turn.completer.complete();
    notifyListeners();
  }

  void _ensureTicking() {
    if (_ticker.isActive) return;
    _lastTick = Duration.zero;
    unawaited(_ticker.start());
  }

  void _onTick(Duration elapsed) {
    final dt = (elapsed - _lastTick).inMicroseconds / 1e6;
    _lastTick = elapsed;
    if (physics.isSpinning) {
      _orientation = (physics.step(dt) * _orientation).normalized();
    }
    _stepReset(dt);
    _stepTurn(dt);
    notifyListeners();
    if (!physics.isSpinning && _reset == null && _turn == null) _ticker.stop();
  }

  void _stepReset(double dt) {
    final reset = _reset;
    if (reset == null) return;
    reset.elapsed += Duration(microseconds: (dt * 1e6).round());
    final t = (reset.elapsed.inMicroseconds / kResetDuration.inMicroseconds).clamp(0.0, 1.0);
    _orientation = reset.from.slerp(home, Curves.easeOut.transform(t));
    if (t >= 1) _reset = null;
  }

  void _stepTurn(double dt) {
    final turn = _turn;
    if (turn == null) return;
    turn.elapsed += dt;
    final t = (turn.elapsed / turn.seconds).clamp(0.0, 1.0);
    final angle = TurnPose.fullAngle(turn.pose.move) * Curves.easeInOut.transform(t);
    turn.pose = turn.pose.withAngle(angle);
    if (t >= 1) {
      _turn = null;
      turn.completer.complete();
    }
  }

  @override
  void dispose() {
    _turn?.completer.complete();
    _ticker.dispose();
    super.dispose();
  }
}

class _Reset {
  _Reset(this.from, this.elapsed);
  final Quat from;
  Duration elapsed;
}

class _Turn {
  _Turn(this.pose, Duration duration) : seconds = duration.inMicroseconds / 1e6;
  TurnPose pose;
  final double seconds;
  double elapsed = 0;
  final Completer<void> completer = Completer<void>();
}
