import 'package:cube_core/cube_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:solve_my_cube/app/theme/app_theme.dart';
import 'package:solve_my_cube/features/visualize/puzzle_controller.dart';
import 'package:solve_my_cube/features/visualize/puzzle_view.dart';
import 'package:solve_my_cube/features/visualize/spin_physics.dart';

void main() {
  test('a fling slows down monotonically and stops', () {
    final physics = SpinPhysics(friction: 1.2)..fling(800, 0);
    var last = physics.angularVelocity.length;
    var steps = 0;
    while (physics.isSpinning) {
      physics.step(1 / 60);
      final speed = physics.angularVelocity.length;
      expect(speed, lessThanOrEqualTo(last));
      last = speed;
      steps++;
      expect(steps, lessThan(60 * 30), reason: 'must stop within 30 s');
    }
  });

  test('speed is capped', () {
    final physics = SpinPhysics(maxSpeed: 12)..fling(1e6, 1e6);
    expect(physics.angularVelocity.length, closeTo(12, 1e-9));
  });

  test('higher friction stops sooner', () {
    int stepsToStop(double friction) {
      final p = SpinPhysics(friction: friction)..fling(800, 0);
      var n = 0;
      while (p.isSpinning) {
        p.step(1 / 60);
        n++;
      }
      return n;
    }

    expect(stepsToStop(6), lessThan(stepsToStop(1.2)));
  });

  test('dragging right turns the front towards the right', () {
    final q = SpinPhysics.dragRotation(40, 0);
    expect(q.rotate(const Vec3d(0, 0, 1)).x, greaterThan(0));
  });

  testWidgets('fling keeps rotating after release; a tap catches it', (tester) async {
    late PuzzleController controller;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.build(brightness: Brightness.dark),
        home: _Host(onController: (c) => controller = c),
      ),
    );
    final start = controller.orientation;
    await tester.fling(find.byType(PuzzleView), const Offset(200, 0), 1500);
    await tester.pump(const Duration(milliseconds: 16));
    final afterRelease = controller.orientation;
    await tester.pump(const Duration(milliseconds: 300));
    expect(controller.isSpinning, isTrue);
    expect(controller.orientation, isNot(afterRelease));
    expect(controller.orientation, isNot(start));

    await tester.tapAt(tester.getCenter(find.byType(PuzzleView)));
    await tester.pump();
    expect(controller.isSpinning, isFalse);

    controller.resetToFront();
    await tester.pumpAndSettle();
    final v = controller.orientation.rotate(const Vec3d(0, 0, 1));
    final home = controller.home.rotate(const Vec3d(0, 0, 1));
    expect((v - home).length, lessThan(1e-6));
  });
}

class _Host extends StatefulWidget {
  const _Host({required this.onController});

  final ValueChanged<PuzzleController> onController;

  @override
  State<_Host> createState() => _HostState();
}

class _HostState extends State<_Host> with SingleTickerProviderStateMixin {
  late final PuzzleController _c = PuzzleController(vsync: this);

  @override
  void initState() {
    super.initState();
    widget.onController(_c);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Center(
      child: SizedBox.square(
        dimension: 300,
        child: PuzzleView(kind: const NxN(3), controller: _c),
      ),
    ),
  );
}
