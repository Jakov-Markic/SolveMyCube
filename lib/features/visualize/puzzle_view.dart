import 'package:cube_core/cube_core.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import '../../app/theme/cube_colors.dart';
import 'puzzle_controller.dart';
import 'puzzle_frame.dart';
import 'renderer/canvas_puzzle_renderer.dart';
import 'renderer/puzzle_renderer.dart';

/// Shared renderer: one per app, it caches mesh buffers per puzzle.
final PuzzleRenderer kPuzzleRenderer = CanvasPuzzleRenderer();

/// Interactive 3D puzzle: drag to rotate, flick to spin, double-tap for the
/// front view, tap a sticker (when [onStickerTap] is set). Used by the
/// preview, the 3D painter and the solution player.
class PuzzleView extends StatelessWidget {
  const PuzzleView({
    super.key,
    required this.kind,
    required this.controller,
    this.stickerColors,
    this.highlights = const {},
    this.arrow,
    this.onStickerTap,
    this.semanticLabel,
  });

  final PuzzleKind kind;
  final PuzzleController controller;

  /// One colour per sticker; null shows the solved puzzle.
  final List<Color>? stickerColors;
  final Set<int> highlights;

  /// Move shown as an arrow on the cube (solution player).
  final Move? arrow;
  final ValueChanged<int>? onStickerTap;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final cubeColors = CubeColors.of(context);
    final geometry = PuzzleGeometry.of(kind);
    final colors = stickerColors ?? solvedColors(geometry, cubeColors);
    final argb = [for (final c in colors) c.toARGB32()];
    PuzzleFrame frameNow() => PuzzleFrame(
      geometry: geometry,
      orientation: controller.orientation,
      stickerColors: argb,
      bodyColor: cubeColors.body.toARGB32(),
      turn: controller.turnPose,
      highlights: highlights,
      highlightColor: cubeColors.highlight.toARGB32(),
      arrow: controller.isTurning ? null : arrow,
    );
    return Semantics(
      label: semanticLabel ?? '${kind.name}, 3D view',
      image: true,
      child: LayoutBuilder(
        builder: (context, constraints) => _Gestures(
          controller: controller,
          onTap: onStickerTap == null
              ? null
              : (position) {
                  if (controller.isSpinning || controller.isTurning) return;
                  final hit = kPuzzleRenderer.hitTest(position, constraints.biggest, frameNow());
                  if (hit != null) onStickerTap!(hit);
                },
          child: RepaintBoundary(
            child: CustomPaint(
              size: constraints.biggest,
              painter: _PuzzlePainter(controller, frameNow),
            ),
          ),
        ),
      ),
    );
  }

  /// Solved-state colours of every sticker of [geometry].
  static List<Color> solvedColors(PuzzleGeometry geometry, CubeColors c) {
    final slots = c.slotColors(geometry.kind);
    return [for (final s in geometry.stickers) slots[s.colorSlot]];
  }
}

class _PuzzlePainter extends CustomPainter {
  _PuzzlePainter(this.controller, this.frame) : super(repaint: controller);

  final PuzzleController controller;
  final PuzzleFrame Function() frame;

  @override
  void paint(Canvas canvas, Size size) => kPuzzleRenderer.paint(canvas, size, frame());

  @override
  bool shouldRepaint(_PuzzlePainter old) => true;
}

/// Drag / fling / tap / double-tap handling for [PuzzleView]. Drags never
/// paint; a tap only counts when the finger barely moved.
class _Gestures extends StatelessWidget {
  const _Gestures({required this.controller, required this.child, this.onTap});

  final PuzzleController controller;
  final Widget child;
  final ValueChanged<Offset>? onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onPanDown: (_) => controller.catchSpin(),
      onPanUpdate: (d) => controller.drag(d.delta.dx, d.delta.dy),
      onPanEnd: (d) =>
          controller.fling(d.velocity.pixelsPerSecond.dx, d.velocity.pixelsPerSecond.dy),
      onTapUp: onTap == null ? null : (d) => onTap!(d.localPosition),
      // While painting, single taps must not wait for a double-tap check;
      // the Front view button resets instead.
      onDoubleTap: onTap == null ? controller.resetToFront : null,
      dragStartBehavior: DragStartBehavior.down,
      child: child,
    );
  }
}
