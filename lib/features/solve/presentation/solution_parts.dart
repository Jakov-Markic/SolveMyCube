import 'package:cube_core/cube_core.dart';
import 'package:flutter/material.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_typography.dart';
import '../../../app/widgets/move_chip.dart';
import '../../../app/widgets/surface_card.dart';
import '../../visualize/puzzle_controller.dart';
import '../../visualize/puzzle_view.dart';
import '../application/solution_controller.dart';

export 'player_controls.dart';

/// Stage card: step counter, stage name and the animated cube with arrow.
class SolutionStage extends StatelessWidget {
  const SolutionStage({
    super.key,
    required this.controller,
    required this.puzzle,
    required this.colors,
  });

  final SolutionController controller;
  final PuzzleController puzzle;
  final Map<Face, Color> colors;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    final overline = AppTextStyles.of(context).overline;
    final scheme = Theme.of(context).colorScheme;
    final stepText = c.isDone ? 'SOLVED' : 'STEP ${c.step + 1} OF ${c.moves.length}';
    return SurfaceCard(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 10),
      child: Column(
        spacing: AppSpacing.xs,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(stepText, style: overline.copyWith(color: scheme.onSurfaceVariant)),
              ),
              Text(
                c.currentStage?.name.toUpperCase() ?? '',
                style: overline.copyWith(color: scheme.primary),
              ),
            ],
          ),
          SizedBox(
            height: 240,
            child: PuzzleView(
              kind: NxN(c.state.size),
              controller: puzzle,
              stickerColors: [for (final f in c.state.facelets) colors[f]!],
              arrow: c.currentMove == null ? null : Move.parse(c.currentMove!),
            ),
          ),
        ],
      ),
    );
  }
}

/// Big move letter plus its meaning in plain words.
class CurrentMoveCard extends StatelessWidget {
  const CurrentMoveCard({super.key, required this.move});

  final String? move;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final description = move == null ? null : MoveDescription.parse(move!);
    return SurfaceCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Row(
        spacing: 14,
        children: [
          Container(
            width: 64,
            height: 64,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppTokens.of(context).soft(scheme.primary),
              borderRadius: BorderRadius.circular(AppRadius.md),
            ),
            child: Text(
              move ?? '✓',
              style: AppTextStyles.of(context).monoXL.copyWith(color: scheme.primary, fontSize: 32),
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 2,
              children: [
                Text(description?.title ?? 'All moves done', style: text.labelLarge),
                Text(description?.sentence ?? 'The cube is solved.', style: text.bodySmall),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// One bar per stage (Cross / F2L / OLL / PLL), green with a check when done.
class StageProgress extends StatelessWidget {
  const StageProgress({super.key, required this.controller});

  final SolutionController controller;

  @override
  Widget build(BuildContext context) {
    final success = AppTokens.of(context).success;
    final text = Theme.of(context).textTheme;
    return Row(
      spacing: 6,
      children: [
        for (final stage in controller.stages)
          Expanded(
            child: Builder(
              builder: (context) {
                final p = controller.progressOf(stage);
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: AppSpacing.xs,
                  children: [
                    AppProgressBar(value: p, color: p >= 1 ? success : null),
                    Row(
                      spacing: 3,
                      children: [
                        if (p >= 1) Icon(Icons.check, size: 12, color: success),
                        Text(stage.name, style: p > 0 ? text.bodyMedium : text.bodySmall),
                      ],
                    ),
                  ],
                );
              },
            ),
          ),
      ],
    );
  }
}

/// Horizontal strip of moves; tapping one jumps there. Keeps the current
/// move in view.
class MoveStrip extends StatelessWidget {
  const MoveStrip({super.key, required this.controller});

  final SolutionController controller;

  /// Chip width plus gap, for centring the current move.
  static const double _slot = 46;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    return SizedBox(
      height: 44,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final offset = (c.step * _slot - constraints.maxWidth / 2 + _slot / 2).clamp(
            0.0,
            double.infinity,
          );
          return ListView.separated(
            controller: ScrollController(initialScrollOffset: offset),
            scrollDirection: Axis.horizontal,
            itemCount: c.moves.length,
            separatorBuilder: (_, _) => const SizedBox(width: 6),
            itemBuilder: (context, i) => SizedBox(
              width: 40,
              child: MoveChip(
                move: c.moves[i],
                state: i < c.step
                    ? MoveChipState.done
                    : i == c.step
                    ? MoveChipState.current
                    : MoveChipState.upcoming,
                onTap: () => c.seek(i),
              ),
            ),
          );
        },
      ),
    );
  }
}
