import 'package:cube_core/cube_core.dart';
import 'package:flutter/material.dart';

import '../../../app/theme/cube_colors.dart';
import '../application/scan_session.dart';

/// Flat net of the cube (U on top, L F R B in the middle, D below), with
/// highlighted stickers ringed. Used by the review screen.
class CubeNet extends StatelessWidget {
  const CubeNet({super.key, required this.session, this.highlights = const {}, this.cell = 17});

  final ScanSession session;
  final Set<int> highlights;
  final double cell;

  // dart format off
  static const Map<Face, (int, int)> _slot = {
    Face.U: (1, 0), Face.L: (0, 1), Face.F: (1, 1), Face.R: (2, 1), Face.B: (3, 1), Face.D: (1, 2),
  };
  // dart format on

  @override
  Widget build(BuildContext context) {
    final n = session.size;
    final gap = cell * 0.12;
    final faceSize = n * cell + (n - 1) * gap;
    final faceGap = cell * 0.45;
    final colors = CubeColors.of(context);
    final geometry = CubeGeometry.of(n);
    return SizedBox(
      width: 4 * faceSize + 3 * faceGap,
      height: 3 * faceSize + 2 * faceGap,
      child: Stack(
        children: [
          for (final face in Face.values)
            for (var row = 0; row < n; row++)
              for (var col = 0; col < n; col++)
                Positioned(
                  left: _slot[face]!.$1 * (faceSize + faceGap) + col * (cell + gap),
                  top: _slot[face]!.$2 * (faceSize + faceGap) + row * (cell + gap),
                  child: _Sticker(
                    size: cell,
                    color: session.colorAt(geometry.index(face, row, col)) ?? colors.unpainted,
                    ring: highlights.contains(geometry.index(face, row, col))
                        ? colors.highlight
                        : null,
                  ),
                ),
        ],
      ),
    );
  }
}

class _Sticker extends StatelessWidget {
  const _Sticker({required this.size, required this.color, this.ring});

  final double size;
  final Color color;
  final Color? ring;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(size * 0.18),
      border: ring == null ? null : Border.all(color: ring!, width: 2.5),
    ),
  );
}
