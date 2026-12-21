import 'dart:ui';

import 'package:cube_core/cube_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:solve_my_cube/features/visualize/puzzle_frame.dart';
import 'package:solve_my_cube/features/visualize/renderer/canvas_puzzle_renderer.dart';
import 'package:solve_my_cube/features/visualize/view_transform.dart';

PuzzleFrame _frame(PuzzleKind kind, Quat q, {TurnPose? turn}) {
  final g = PuzzleGeometry.of(kind);
  return PuzzleFrame(
    geometry: g,
    orientation: q,
    stickerColors: [for (final s in g.stickers) 0xFF000000 | s.colorSlot],
    bodyColor: 0xFF0B0F14,
    turn: turn,
  );
}

/// Screen point of a model point under [frame] in a [size] widget.
Offset _screenOf(PuzzleFrame frame, Size size, Vec3d p) {
  final view = ViewTransform(
    orientation: frame.orientation,
    width: size.width,
    height: size.height,
    modelRadius: frame.geometry.radius,
  );
  final v = view.toView(p);
  return Offset(view.screenX(v.x, v.z), view.screenY(v.y, v.z));
}

void main() {
  final renderer = CanvasPuzzleRenderer();
  const size = Size(300, 300);
  final views = {'default': Quat.yawPitch(-0.62, 0.5), 'other side': Quat.yawPitch(2.3, -0.4)};

  group('hit testing maps sticker centres to their facelet', () {
    for (final n in [3, 4]) {
      for (final entry in views.entries) {
        test('$n×$n, ${entry.key} view', () {
          final frame = _frame(NxN(n), entry.value);
          var checked = 0;
          for (final s in frame.geometry.stickers) {
            final normal = ViewTransform(
              orientation: entry.value,
              width: size.width,
              height: size.height,
              modelRadius: frame.geometry.radius,
            ).toView(s.normal);
            if (normal.z < 0.3) continue; // only clearly visible faces
            final hit = renderer.hitTest(_screenOf(frame, size, s.centre), size, frame);
            expect(hit, s.facelet);
            checked++;
          }
          expect(checked, greaterThanOrEqualTo(2 * n * n));
        });
      }
    }
  });

  test('a point outside the cube hits nothing', () {
    final frame = _frame(const NxN(3), views['default']!);
    expect(renderer.hitTest(const Offset(2, 2), size, frame), isNull);
  });

  test('every catalogue puzzle paints at rest and mid-turn without errors', () {
    for (final entry in PuzzleCatalog.all) {
      final recorder = PictureRecorder();
      renderer.paint(Canvas(recorder), size, _frame(entry.kind, views['default']!));
      recorder.endRecording().dispose();
    }
    for (final token in ['R', "U'", 'M2', 'r', 'x']) {
      final recorder = PictureRecorder();
      final turn = TurnPose(Move.parse(token), 3, 0.6);
      renderer.paint(Canvas(recorder), size, _frame(const NxN(3), views['default']!, turn: turn));
      recorder.endRecording().dispose();
    }
  });

  test('a full turn pose lands every moving sticker on its target', () {
    // Rotating sticker centres by the full turn angle must reproduce the
    // move's facelet permutation, so the animation ends where the state is.
    for (final token in ['R', "U'", 'F2', 'M']) {
      final move = Move.parse(token);
      final g = PuzzleGeometry.of(const NxN(3));
      final pose = TurnPose(move, 3, TurnPose.fullAngle(move));
      final perm = move.permutation(3);
      for (var target = 0; target < perm.length; target++) {
        final source = perm[target];
        if (!pose.moving[source]) continue;
        final moved = g.stickers[source].centre.rotated(pose.axis, pose.angle);
        expect((moved - g.stickers[target].centre).length, lessThan(1e-9));
      }
    }
  });

  test('shading darkens faces away from the light', () {
    expect(shadeFactor(0, 1, 0), greaterThan(shadeFactor(0, -1, 0)));
    expect(shadeArgb(0xFFFFFFFF, 0.5), 0xFF808080);
  });
}
