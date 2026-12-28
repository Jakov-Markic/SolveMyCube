import 'package:cube_core/cube_core.dart';
import 'package:flutter/painting.dart' show Color;

import '../../../core/cube_face.dart';

/// The cube being entered, shared by scan → review → manual input → solve
/// so no screen passes raw nested colour lists.
///
/// Each facelet holds the [Face] whose colour it shows, or null while
/// unpainted. [palette] is for display only: changing it never changes the
/// cube.
class ScanSession {
  ScanSession._(this.size, List<Face?> facelets, this.palette)
    : facelets = List.unmodifiable(facelets);

  /// An empty cube of [size] with the default palette.
  factory ScanSession.empty({int size = 3, Map<Face, Color>? palette}) =>
      ScanSession._(size, List<Face?>.filled(6 * size * size, null), palette ?? kFaceColors);

  /// A session showing [state] (for example a solved or scrambled cube).
  factory ScanSession.fromState(CubeState state) =>
      ScanSession._(state.size, state.facelets, kFaceColors);

  /// From the camera's `[face][row][col]` colour grid (null = not scanned).
  /// A colour is matched to the face whose [palette] colour equals it,
  /// else to the nearest palette colour.
  factory ScanSession.fromColorGrid(
    List<List<List<Color?>>> grid, {
    Map<Face, Color> palette = kFaceColors,
  }) {
    final size = grid.first.length;
    return ScanSession._(size, [
      for (final face in grid)
        for (final row in face)
          for (final colour in row) colour == null ? null : _nearestFace(colour, palette),
    ], palette);
  }

  final int size;

  /// App-order facelets (`[F, R, U, B, L, D][row][col]`). Unmodifiable.
  final List<Face?> facelets;

  final Map<Face, Color> palette;

  int get faceletCount => facelets.length;
  int get perFace => size * size;

  int get paintedCount => facelets.where((f) => f != null).length;
  int get remaining => faceletCount - paintedCount;

  /// How many stickers show each face colour.
  Map<Face, int> get counts {
    final result = {for (final face in Face.values) face: 0};
    for (final f in facelets) {
      if (f != null) result[f] = result[f]! + 1;
    }
    return result;
  }

  /// Every sticker is set and each colour appears exactly `size²` times.
  bool get isComplete => remaining == 0 && counts.values.every((count) => count == perFace);

  /// Whether every sticker of [face] is painted.
  bool isFaceDone(Face face) {
    final start = face.index * perFace;
    for (var i = start; i < start + perFace; i++) {
      if (facelets[i] == null) return false;
    }
    return true;
  }

  Color? colorAt(int facelet) {
    final face = facelets[facelet];
    return face == null ? null : palette[face];
  }

  ScanSession paint(int facelet, Face? face) {
    if (facelets[facelet] == face) return this;
    final next = [...facelets]..[facelet] = face;
    return ScanSession._(size, next, palette);
  }

  ScanSession cleared() => ScanSession.empty(size: size, palette: palette);

  ScanSession withPalette(Map<Face, Color> next) => ScanSession._(size, facelets, next);

  /// The cube as a [CubeState], or null while any sticker is unpainted.
  CubeState? toCubeState() {
    if (remaining > 0) return null;
    return CubeState.fromFacelets([for (final f in facelets) f!]);
  }

  /// Validation of the finished cube, or null while incomplete.
  ValidationResult? validate() {
    final state = toCubeState();
    return state == null ? null : const CubeValidator().validate(state);
  }

  static Face _nearestFace(Color colour, Map<Face, Color> palette) {
    Face? best;
    var bestDistance = double.infinity;
    for (final entry in palette.entries) {
      final d = _distance(colour, entry.value);
      if (d < bestDistance) {
        bestDistance = d;
        best = entry.key;
      }
    }
    return best!;
  }

  static double _distance(Color a, Color b) {
    final dr = a.r - b.r;
    final dg = a.g - b.g;
    final db = a.b - b.b;
    return dr * dr + dg * dg + db * db;
  }
}
