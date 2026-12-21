import 'package:cube_core/cube_core.dart';
import 'package:flutter/material.dart';

import 'color_utils.dart';
import 'cube_face.dart';

/// Bridges the legacy colour grids (`[face][row][col]` of [Color]) and the
/// pure [CubeState] from `cube_core`, while screens and solvers migrate.

/// Converts a colour grid to a [CubeState]. Each sticker becomes the face
/// whose *centre* shows the same colour, so any palette works.
///
/// Throws [ArgumentError] if a sticker matches no centre colour.
CubeState cubeStateFromColors(List<List<List<Color>>> grid) {
  final centres = [for (final face in grid) face[1][1]];
  return CubeState.fromGrid([
    for (final face in grid)
      [
        for (final row in face)
          [for (final colour in row) Face.values[_centreIndex(colour, centres)]],
      ],
  ]);
}

/// Converts a [CubeState] to a colour grid using [palette] (the display
/// colours by default).
List<List<List<Color>>> colorsFromCubeState(
  CubeState state, {
  Map<Face, Color> palette = kFaceColors,
}) => [
  for (final face in state.toGrid())
    [
      for (final row in face) [for (final f in row) palette[f]!],
    ],
];

int _centreIndex(Color colour, List<Color> centres) {
  final i = ColorUtils.getColorCode(colour, centres);
  if (i < 0) {
    throw ArgumentError.value(colour, 'colour', 'matches no centre');
  }
  return i;
}
