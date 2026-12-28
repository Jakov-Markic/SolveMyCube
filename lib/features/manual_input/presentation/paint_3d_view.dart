import 'package:cube_core/cube_core.dart';
import 'package:flutter/material.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/cube_colors.dart';
import '../../../app/widgets/surface_card.dart';
import '../../../core/cube_face.dart';
import '../../scan/application/scan_session.dart';
import '../../visualize/puzzle_controller.dart';
import '../../visualize/puzzle_view.dart';
import '../application/manual_input_controller.dart';

/// 3D painting stage: orientation chip, Front view button, and a cube
/// where a tap paints a sticker. Higher spin friction keeps it controllable.
class Paint3DView extends StatefulWidget {
  const Paint3DView({super.key, required this.controller});

  final ManualInputController controller;

  @override
  State<Paint3DView> createState() => _Paint3DViewState();
}

class _Paint3DViewState extends State<Paint3DView> with SingleTickerProviderStateMixin {
  /// Painting friction (design: ≈6/s, so a flick stops quickly).
  late final PuzzleController _puzzle = PuzzleController(vsync: this, friction: 6);

  @override
  void dispose() {
    _puzzle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    final session = controller.session;
    final unpainted = CubeColors.of(context).unpainted;
    return SurfaceCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        spacing: 6,
        children: [
          Row(
            children: [
              Expanded(
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: _OrientationChip(session: session),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              TextButton.icon(
                onPressed: _puzzle.resetToFront,
                icon: const Icon(Icons.view_in_ar, size: 16),
                label: const Text('Front view'),
                style: TextButton.styleFrom(
                  minimumSize: const Size(kTouchTarget, 40),
                  backgroundColor: AppTokens.of(
                    context,
                  ).soft(Theme.of(context).colorScheme.primary),
                ),
              ),
            ],
          ),
          SizedBox(
            height: 240,
            child: PuzzleView(
              kind: NxN(session.size),
              controller: _puzzle,
              stickerColors: [
                for (var i = 0; i < session.faceletCount; i++) session.colorAt(i) ?? unpainted,
              ],
              highlights: {...controller.invalidFacelets, ?controller.lastPainted},
              onStickerTap: controller.paint,
              semanticLabel: '3×3 cube to paint, ${session.remaining} stickers left',
            ),
          ),
          Text(
            'Drag to rotate · tap a sticker to paint it',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}

/// "Front red · top white": which colours face the user, from the centres.
class _OrientationChip extends StatelessWidget {
  const _OrientationChip({required this.session});

  final ScanSession session;

  @override
  Widget build(BuildContext context) {
    final geometry = CubeGeometry.of(session.size);
    final mid = session.size ~/ 2;
    final front = session.facelets[geometry.index(Face.F, mid, mid)] ?? Face.F;
    final top = session.facelets[geometry.index(Face.U, mid, mid)] ?? Face.U;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainer,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 6,
        children: [
          Container(
            width: 10,
            height: 10,
            decoration: BoxDecoration(
              color: session.palette[front],
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          Flexible(
            child: Text(
              'Front ${kFaceColorNames[front]} · top ${kFaceColorNames[top]}',
              overflow: TextOverflow.ellipsis,
              style: Theme.of(
                context,
              ).textTheme.bodySmall?.copyWith(color: Theme.of(context).colorScheme.onSurface),
            ),
          ),
        ],
      ),
    );
  }
}
