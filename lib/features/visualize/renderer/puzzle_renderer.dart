import 'dart:ui';

import '../puzzle_frame.dart';

/// Draws a puzzle and finds the sticker under a point. Screens and puzzle
/// logic only use this interface, so a GPU renderer (flutter_scene, task
/// D3-9) can replace the canvas one later.
abstract interface class PuzzleRenderer {
  void paint(Canvas canvas, Size size, PuzzleFrame frame);

  /// Sticker index under [point] (widget pixels), or null. Only stickers
  /// that face the camera count.
  int? hitTest(Offset point, Size size, PuzzleFrame frame);
}
