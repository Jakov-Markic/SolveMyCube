import 'package:cube_core/cube_core.dart';
import 'package:flutter/material.dart';

export 'package:cube_core/cube_core.dart' show Face;

extension FaceX on Face {
  String get label => name;

  Color get defaultColor => kFaceColors[this]!;
}

/// Display/storage colour of each face (design system v4 cube colours; the
/// face → colour mapping itself is the app contract: F red, R blue, U white,
/// B orange, L green, D yellow), its plain colour name for instructions such
/// as "Front red · top white", and its label name ("Up face").
// dart format off
const Map<Face, Color> kFaceColors = {
  Face.F: Color(0xFFE5484D), Face.R: Color(0xFF3A8DDE), Face.U: Color(0xFFF4F6F8),
  Face.B: Color(0xFFF7883B), Face.L: Color(0xFF3DB46D), Face.D: Color(0xFFFFD23F),
};
const Map<Face, String> kFaceColorNames = {
  Face.F: 'red', Face.R: 'blue', Face.U: 'white', Face.B: 'orange', Face.L: 'green', Face.D: 'yellow',
};
const Map<Face, String> kFaceNames = {
  Face.F: 'Front', Face.R: 'Right', Face.U: 'Up', Face.B: 'Back', Face.L: 'Left', Face.D: 'Down',
};
// dart format on

/// List of face colors from enum
final List<Color> kFaceColorList = Face.values.map((f) => kFaceColors[f]!).toList(growable: false);

/// Colors actually sampled from real cube photos (two physical cubes, camera-
/// captured under normal indoor lighting - see the CVAT-labeled front-face
/// quads in `shared_datasets/pose_dataset_combined_cvat_8pt`), used only as
/// [FaceColorExtractor]'s classification reference before any per-session
/// calibration exists for an identity. [kFaceColors] stays the idealized
/// Material palette used everywhere a color is *displayed or stored* (manual
/// fill's picker, the cube widget, a captured sticker's saved value) - mixing
/// the two up would make manually-picked colors look inconsistent with the
/// auto-fill result. This palette exists because matching camera pixels
/// against [kFaceColors] directly misclassifies real orange stickers as red
/// with 90%+ confidence: Material's `Colors.orange` (0xFFFF9800) is a pure,
/// zero-blue orange, while a real orange sticker photographs far more
/// desaturated and blue-shifted, landing hue-wise right next to red.
const Map<Face, Color> kMeasuredReferenceColors = {
  Face.F: Color(0xFFCB3442), // red   - measured ~(203, 52, 66)
  Face.R: Color(0xFF025ACF), // blue  - measured ~(2, 90, 207)
  Face.U: Color(0xFFD8DCEC), // white - measured ~(216, 220, 236), slight blue cast
  Face.B: Color(0xFFDE5C32), // orange - measured ~(222, 92, 50)
  Face.L: Color(0xFF14A928), // green - measured ~(20, 169, 40)
  Face.D: Color(0xFFD5C424), // yellow - measured ~(213, 196, 36)
};
