import 'dart:ui' as ui;

import 'package:cube_core/cube_core.dart';
import 'package:flutter/material.dart';

import '../../app/theme/cube_colors.dart';
import 'puzzle_controller.dart';
import 'puzzle_frame.dart';
import 'puzzle_view.dart';

/// Default camera per puzzle kind (the Pyraminx looks better from lower).
Quat defaultOrientation(PuzzleKind kind) => switch (kind) {
  Pyraminx() => Quat.yawPitch(-0.05, 0.25),
  _ => Quat.yawPitch(kDefaultYaw, kDefaultPitch),
};

/// Solved puzzles recorded once as [ui.Picture]s and replayed, so Home and
/// the picker draw a dozen 3D thumbnails without recomputing them.
abstract final class ThumbnailCache {
  static final Map<(String, double), ui.Picture> _pictures = {};

  static ui.Picture pictureFor(PuzzleKind kind, double size, CubeColors c) =>
      _pictures.putIfAbsent((kind.id, size), () {
        final recorder = ui.PictureRecorder();
        final geometry = PuzzleGeometry.of(kind);
        kPuzzleRenderer.paint(
          Canvas(recorder),
          Size.square(size),
          PuzzleFrame(
            geometry: geometry,
            orientation: defaultOrientation(kind),
            stickerColors: [
              for (final color in PuzzleView.solvedColors(geometry, c)) color.toARGB32(),
            ],
            bodyColor: c.body.toARGB32(),
          ),
        );
        return recorder.endRecording();
      });
}

/// A small static 3D render of a solved puzzle.
class PuzzleThumbnail extends StatelessWidget {
  const PuzzleThumbnail({super.key, required this.kind, this.size = 52, this.opacity = 1});

  final PuzzleKind kind;
  final double size;
  final double opacity;

  @override
  Widget build(BuildContext context) {
    final picture = ThumbnailCache.pictureFor(kind, size, CubeColors.of(context));
    return Opacity(
      opacity: opacity,
      child: RepaintBoundary(
        child: CustomPaint(size: Size.square(size), painter: _PicturePainter(picture)),
      ),
    );
  }
}

class _PicturePainter extends CustomPainter {
  const _PicturePainter(this.picture);

  final ui.Picture picture;

  @override
  void paint(Canvas canvas, Size size) => canvas.drawPicture(picture);

  @override
  bool shouldRepaint(_PicturePainter old) => old.picture != picture;
}
