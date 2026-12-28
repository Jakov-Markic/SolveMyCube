import 'package:cube_core/cube_core.dart';
import 'package:flutter/material.dart';

import '../../../app/routes.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_typography.dart';
import '../../../app/widgets/app_button.dart';
import '../../../app/widgets/surface_card.dart';
import '../../visualize/thumbnail_cache.dart';

/// 08 Solved: closes the loop with the result, three stats and next steps.
class SolvedPage extends StatelessWidget {
  const SolvedPage({
    super.key,
    required this.moveCount,
    required this.stageCount,
    required this.elapsed,
    required this.onReplay,
  });

  final int moveCount;
  final int stageCount;
  final Duration elapsed;
  final VoidCallback onReplay;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final success = AppTokens.of(context).success;
    final minutes = elapsed.inMinutes;
    final seconds = (elapsed.inSeconds % 60).toString().padLeft(2, '0');
    return Scaffold(
      appBar: AppBar(leading: const CloseButton()),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(AppSpacing.page, 0, AppSpacing.page, AppSpacing.xl),
          child: Column(
            spacing: AppSpacing.lg,
            children: [
              const PuzzleThumbnail(kind: NxN(3), size: 200),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: AppTokens.of(context).soft(success),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Text(
                  '✓ All $moveCount moves done',
                  style: text.labelMedium?.copyWith(color: success),
                ),
              ),
              Text('Solved!', style: text.headlineLarge),
              Text('Your cube matches the solved state.', style: text.bodyMedium),
              Row(
                spacing: AppSpacing.sm,
                children: [
                  _Stat('Moves', '$moveCount'),
                  _Stat('Stages', '$stageCount / $stageCount'),
                  _Stat('Time', '$minutes:$seconds'),
                ],
              ),
              const Spacer(),
              AppButton(
                label: 'Scan another cube',
                icon: Icons.photo_camera,
                height: 56,
                onPressed: () {
                  Navigator.of(context).popUntil((route) => route.isFirst);
                  AppRoutes.scan(context);
                },
              ),
              Row(
                spacing: AppSpacing.md,
                children: [
                  Expanded(
                    child: AppButton(
                      label: 'Replay',
                      icon: Icons.replay,
                      variant: AppButtonVariant.outline,
                      onPressed: () {
                        onReplay();
                        Navigator.of(context).pop();
                      },
                    ),
                  ),
                  Expanded(
                    child: AppButton(
                      label: 'Done',
                      icon: Icons.home_outlined,
                      variant: AppButtonVariant.outline,
                      onPressed: () => Navigator.of(context).popUntil((route) => route.isFirst),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: SurfaceCard(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: AppSpacing.xs,
          children: [
            Text(label, style: Theme.of(context).textTheme.bodySmall),
            Text(value, style: AppTextStyles.of(context).monoL),
          ],
        ),
      ),
    );
  }
}
