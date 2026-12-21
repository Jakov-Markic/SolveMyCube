import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:solve_my_cube/features/timer/application/timer_controller.dart';

void main() {
  test('format is mm:ss.cc', () {
    expect(TimerController.format(const Duration(seconds: 72, milliseconds: 480)), '01:12.48');
  });

  // testWidgets runs in fake async, so pump() advances the timers.
  testWidgets('hold, release to start, press to stop records a time', (tester) async {
    final t = TimerController(random: Random(1));
    final scramble = t.scramble;
    t.press();
    expect(t.phase, TimerPhase.holding);
    await tester.pump(TimerController.holdToArm);
    expect(t.phase, TimerPhase.ready);
    t.release();
    expect(t.phase, TimerPhase.running);
    t.press();
    expect(t.phase, TimerPhase.stopped);
    expect(t.times, hasLength(1));
    expect(t.scramble, isNot(scramble));
    t.dispose();
  });

  testWidgets('a short tap does not start the timer', (tester) async {
    final t = TimerController(random: Random(1))..press();
    await tester.pump(const Duration(milliseconds: 50));
    t.release();
    expect(t.phase, TimerPhase.idle);
    t.dispose();
  });

  test('average of 5 drops best and worst', () {
    final t = TimerController(random: Random(1));
    t.times.addAll([
      for (final s in [10, 20, 30, 40, 100]) Duration(seconds: s),
    ]);
    expect(t.averageOf5, const Duration(seconds: 30));
    expect(t.best, const Duration(seconds: 10));
    t.dispose();
  });
}
