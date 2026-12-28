import 'package:flutter/material.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/widgets/surface_card.dart';
import '../../../core/cube_face.dart';
import '../application/manual_input_controller.dart';

/// "PAINT WITH" swatches, each with its count (9/9 turns green with a
/// check, more than 9 turns red).
class PaletteRow extends StatelessWidget {
  const PaletteRow({super.key, required this.controller, required this.onEdit});

  final ManualInputController controller;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final counts = controller.session.counts;
    final target = controller.session.perFace;
    return Column(
      spacing: AppSpacing.sm,
      children: [
        SectionLabel(
          'Paint with',
          trailing: TextButton.icon(
            onPressed: onEdit,
            icon: const Icon(Icons.edit, size: 16),
            label: const Text('Edit colours'),
          ),
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            for (final face in Face.values)
              _Swatch(
                color: controller.session.palette[face]!,
                name: kFaceColorNames[face]!,
                count: counts[face]!,
                target: target,
                selected: controller.paintFace == face,
                onTap: () => controller.selectPaint(face),
              ),
          ],
        ),
      ],
    );
  }
}

class _Swatch extends StatelessWidget {
  const _Swatch({
    required this.color,
    required this.name,
    required this.count,
    required this.target,
    required this.selected,
    required this.onTap,
  });

  final Color color;
  final String name;
  final int count;
  final int target;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final tokens = AppTokens.of(context);
    final countColor = count == target
        ? tokens.success
        : count > target
        ? scheme.error
        : scheme.onSurfaceVariant;
    return Semantics(
      button: true,
      selected: selected,
      label: '$name, $count of $target',
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onTap,
        child: Column(
          spacing: AppSpacing.xs,
          children: [
            Container(
              width: 48,
              height: 48,
              padding: const EdgeInsets.all(3),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(AppRadius.md + 2),
                border: Border.all(
                  color: selected ? scheme.onSurface : Colors.transparent,
                  width: 2,
                ),
              ),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(AppRadius.md - 2),
                ),
              ),
            ),
            Text(
              '${count == target ? '✓ ' : ''}$count/$target',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(color: countColor),
            ),
          ],
        ),
      ),
    );
  }
}
