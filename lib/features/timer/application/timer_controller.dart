import 'dart:async';
import 'dart:math' as math;

import 'package:cube_core/cube_core.dart';
import 'package:flutter/foundation.dart';

enum TimerPhase { idle, holding, ready, running, stopped }

/// Speed-solve timer: hold to arm, release to start, tap to stop. Keeps
/// this session's times (not saved yet; solve history is roadmap P5-3).
class TimerController extends ChangeNotifier {
  TimerController({math.Random? random}) : _random = random ?? math.Random() {
    scramble = generateScramble(_random);
  }

  /// How long the card must be held before release starts the timer.
  static const Duration holdToArm = Duration(milliseconds: 300);

  final math.Random _random;
  final Stopwatch _stopwatch = Stopwatch();
  Timer? _ticker;
  Timer? _armTimer;

  TimerPhase phase = TimerPhase.idle;
  late String scramble;
  final List<Duration> times = [];

  Duration get elapsed => _stopwatch.elapsed;

  Duration? get best => times.isEmpty ? null : times.reduce(_min);

  /// Mean of the last 5 without the best and worst (WCA ao5), or null.
  Duration? get averageOf5 {
    if (times.length < 5) return null;
    final last = [...times.sublist(times.length - 5)]..sort();
    final middle = last.sublist(1, 4);
    final micros = middle.fold<int>(0, (sum, d) => sum + d.inMicroseconds);
    return Duration(microseconds: micros ~/ 3);
  }

  void newScramble() {
    scramble = generateScramble(_random);
    notifyListeners();
  }

  /// Finger down on the card: stops a running timer, else starts arming.
  void press() {
    if (phase == TimerPhase.running) {
      _stop();
      return;
    }
    phase = TimerPhase.holding;
    _armTimer?.cancel();
    _armTimer = Timer(holdToArm, () {
      phase = TimerPhase.ready;
      notifyListeners();
    });
    notifyListeners();
  }

  /// Finger up: starts the timer if it was held long enough.
  void release() {
    _armTimer?.cancel();
    if (phase == TimerPhase.ready) {
      _start();
    } else if (phase == TimerPhase.holding) {
      phase = _stopwatch.elapsed == Duration.zero ? TimerPhase.idle : TimerPhase.stopped;
      notifyListeners();
    }
  }

  void reset() {
    _ticker?.cancel();
    _stopwatch
      ..stop()
      ..reset();
    phase = TimerPhase.idle;
    notifyListeners();
  }

  void _start() {
    _stopwatch
      ..reset()
      ..start();
    phase = TimerPhase.running;
    _ticker = Timer.periodic(const Duration(milliseconds: 16), (_) => notifyListeners());
    notifyListeners();
  }

  void _stop() {
    _stopwatch.stop();
    _ticker?.cancel();
    times.add(_stopwatch.elapsed);
    phase = TimerPhase.stopped;
    scramble = generateScramble(_random);
    notifyListeners();
  }

  static Duration _min(Duration a, Duration b) => a < b ? a : b;

  /// `mm:ss.cc`.
  static String format(Duration d) {
    final minutes = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final seconds = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    final centis = (d.inMilliseconds.remainder(1000) ~/ 10).toString().padLeft(2, '0');
    return '$minutes:$seconds.$centis';
  }

  @override
  void dispose() {
    _ticker?.cancel();
    _armTimer?.cancel();
    super.dispose();
  }
}
