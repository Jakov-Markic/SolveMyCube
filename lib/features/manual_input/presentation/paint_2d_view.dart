import 'package:cube_core/cube_core.dart';
import 'package:flutter/material.dart';

import '../../../app/theme/app_spacing.dart';
import '../../../app/widgets/face_tab.dart';
import '../../../app/widgets/sticker_tile.dart';
import '../../../app/widgets/surface_card.dart';
import '../../../core/cube_face.dart';
import '../application/manual_input_controller.dart';

/// What the user should hold towards them for each face (app orientation:
/// F/R/B/L with U on top, U with B on top, D with F on top).
// dart format off
const Map<Face, Face> _upOf = {
  Face.F: Face.U, Face.R: Face.U, Face.B: Face.U, Face.L: Face.U, Face.U: Face.B, Face.D: Face.F,
};
// dart format on

/// 2D painter: face tabs and one face as a big sticker grid. Edits the same
/// session as the 3D painter.
class Paint2DView extends StatelessWidget {
  const Paint2DView({super.key, required this.controller});

  final ManualInputController controller;

  @override
  Widget build(BuildContext context) {
    final session = controller.session;
    final face = controller.activeFace;
    final palette = session.palette;
    final invalid = controller.invalidFacelets;
    final geometry = CubeGeometry.of(session.size);
    final text = Theme.of(context).textTheme;
    return Column(
      spacing: 14,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            for (final f in const [Face.U, Face.F, Face.R, Face.D, Face.B, Face.L])
              FaceTab(
                letter: f.name,
                centreColor: palette[f]!,
                isActive: f == face,
                isDone: session.isFaceDone(f),
                onTap: () => controller.showFace(f),
              ),
          ],
        ),
        SurfaceCard(
          child: Column(
            spacing: AppSpacing.md,
            children: [
              Align(
                alignment: Alignment.centerLeft,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('${kFaceNames[face]} face', style: text.titleMedium),
                    Text(
                      '${_cap(kFaceColorNames[face]!)} centre · '
                      '${kFaceColorNames[_upOf[face]]} on top',
                      style: text.bodySmall,
                    ),
                  ],
                ),
              ),
              for (var row = 0; row < session.size; row++)
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  spacing: AppSpacing.sm,
                  children: [
                    for (var col = 0; col < session.size; col++)
                      _cell(geometry.index(face, row, col), invalid),
                  ],
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _cell(int index, Set<int> invalid) => StickerTile(
    color: controller.session.colorAt(index),
    size: 76,
    highlighted: invalid.contains(index),
    onTap: () => controller.paint(index),
    semanticLabel: 'Sticker ${index % 9 + 1}',
  );

  static String _cap(String s) => s[0].toUpperCase() + s.substring(1);
}
