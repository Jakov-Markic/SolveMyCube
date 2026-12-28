import 'package:cube_core/cube_core.dart';
import 'package:flutter/material.dart';

import '../../core/cube_face.dart';

/// Puzzle colours (same in both themes, DESIGN_SYSTEM.md "Cube colours").
@immutable
class CubeColors extends ThemeExtension<CubeColors> {
  const CubeColors({
    this.faces = kFaceColors,
    this.body = const Color(0xFF0B0F14),
    this.unpainted = const Color(0xFF56667A),
    this.highlight = const Color(0xFFF2555A),
  });

  /// Colour of each cube face (the app's face → colour contract).
  final Map<Face, Color> faces;

  /// Plastic between the stickers.
  final Color body;

  /// A sticker the user has not painted yet.
  final Color unpainted;

  /// Ring around a selected or wrong sticker.
  final Color highlight;

  static const Color purple = Color(0xFF8E5BD6);
  static const Color pink = Color(0xFFF27BB3);
  static const Color lime = Color(0xFFA6D64A);
  static const Color beige = Color(0xFFE8D3A2);
  static const Color lightBlue = Color(0xFF6FD3F2);
  static const Color grey = Color(0xFF9AA5B1);

  static CubeColors of(BuildContext context) =>
      Theme.of(context).extension<CubeColors>() ?? const CubeColors();

  Color face(Face face) => faces[face]!;

  /// Solved colour of each colour slot of [kind] (see
  /// `PuzzleGeometry.colorSlotCount`).
  List<Color> slotColors(PuzzleKind kind) {
    Color f(Face x) => faces[x]!;
    return switch (kind) {
      NxN() || Skewb() => [for (final x in Face.values) f(x)],
      Pyraminx() => [f(Face.L), f(Face.F), f(Face.R), f(Face.D)],
      // dart format off
      Minx() => [
        f(Face.L), f(Face.U), f(Face.F), purple, f(Face.D), f(Face.R),
        lime, pink, f(Face.B), lightBlue, beige, grey,
      ],
      // dart format on
    };
  }

  @override
  CubeColors copyWith({Color? body, Color? unpainted}) => CubeColors(
    faces: faces,
    body: body ?? this.body,
    unpainted: unpainted ?? this.unpainted,
    highlight: highlight,
  );

  @override
  CubeColors lerp(CubeColors? other, double t) => this;
}
