import 'package:cube_core/cube_core.dart';
import 'package:flutter/material.dart';

import '../../../app/routes.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_typography.dart';
import '../../../app/widgets/app_button.dart';
import '../../../app/widgets/app_top_bar.dart';
import '../../../app/widgets/surface_card.dart';
import '../../../core/cube_face.dart';
import '../../visualize/thumbnail_cache.dart';
import 'puzzle_tile.dart';

/// 01 Home: hero with the scan call to action, popular puzzles from the
/// catalogue, "All puzzles" and the notation teaser.
class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppTopBar(
        title: 'SolveMyCube',
        large: true,
        leading: const Padding(
          padding: EdgeInsets.fromLTRB(AppSpacing.page, 0, 10, 0),
          child: _Logo(),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.page,
          AppSpacing.xs,
          AppSpacing.page,
          AppSpacing.lg,
        ),
        children: [
          const _Hero(),
          const SizedBox(height: AppSpacing.md),
          const SectionLabel('Popular puzzles'),
          const SizedBox(height: AppSpacing.sm),
          const _PopularRow(),
          const SizedBox(height: AppSpacing.md),
          _LinkCard(
            leading: const _ThumbStack(),
            title: 'All puzzles',
            subtitle:
                '${PuzzleCatalog.all.length} puzzles · 2×2 to 11×11, Pyraminx, Megaminx, Skewb',
            onTap: () => AppRoutes.picker(context),
          ),
          const SizedBox(height: AppSpacing.md),
          _LinkCard(
            leading: const _MoveBadge("R'"),
            title: 'New to cube notation?',
            subtitle: "Learn what R, U' and F2 mean in 1 minute",
            onTap: () => AppRoutes.notation(context),
          ),
        ],
      ),
    );
  }
}

class _Hero extends StatelessWidget {
  const _Hero();

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    return SurfaceCard(
      child: Column(
        spacing: AppSpacing.md,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: AppSpacing.sm,
                  children: [
                    Text(
                      'READY WHEN YOU ARE',
                      style: AppTextStyles.of(context).overline.copyWith(color: scheme.primary),
                    ),
                    Text('Scan it.\nSolve it.\nLearn it.', style: text.headlineLarge),
                    Text(
                      'Follow every turn in 3D.',
                      style: text.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
                    ),
                  ],
                ),
              ),
              const PuzzleThumbnail(kind: NxN(3), size: 120),
            ],
          ),
          AppButton(
            label: 'Scan your 3×3',
            icon: Icons.photo_camera,
            height: 56,
            onPressed: () => AppRoutes.scan(context),
          ),
          AppButton(
            label: 'Enter colours by hand',
            icon: Icons.grid_view,
            variant: AppButtonVariant.ghost,
            height: 48,
            onPressed: () => AppRoutes.manualInput(context),
          ),
        ],
      ),
    );
  }
}

class _PopularRow extends StatelessWidget {
  const _PopularRow();

  @override
  Widget build(BuildContext context) {
    return Row(
      spacing: AppSpacing.sm,
      children: [
        for (final entry in PuzzleCatalog.popular)
          Expanded(
            child: PuzzleTile(
              entry: entry,
              height: 108,
              thumbSize: 48,
              onTap: () => AppRoutes.preview(context, entry.kind),
            ),
          ),
      ],
    );
  }
}

class _LinkCard extends StatelessWidget {
  const _LinkCard({
    required this.leading,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final Widget leading;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return SurfaceCard(
      onTap: onTap,
      padding: const EdgeInsets.fromLTRB(12, 12, 8, 12),
      child: Row(
        spacing: AppSpacing.md,
        children: [
          leading,
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 2,
              children: [
                Text(title, style: text.labelLarge),
                Text(subtitle, style: text.bodySmall),
              ],
            ),
          ),
          Icon(Icons.chevron_right, color: Theme.of(context).colorScheme.onSurfaceVariant),
        ],
      ),
    );
  }
}

class _ThumbStack extends StatelessWidget {
  const _ThumbStack();

  @override
  Widget build(BuildContext context) {
    return const SizedBox(
      width: 96,
      height: 40,
      child: Stack(
        children: [
          PuzzleThumbnail(kind: Minx(MinxVariant.mega), size: 40),
          Positioned(left: 28, child: PuzzleThumbnail(kind: NxN(5), size: 40)),
          Positioned(left: 56, child: PuzzleThumbnail(kind: Skewb(), size: 40)),
        ],
      ),
    );
  }
}

class _MoveBadge extends StatelessWidget {
  const _MoveBadge(this.move);

  final String move;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      width: 44,
      height: 44,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: AppTokens.of(context).soft(scheme.primary),
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
      child: Text(move, style: AppTextStyles.of(context).monoL.copyWith(color: scheme.primary)),
    );
  }
}

/// 3×3 sticker grid logo.
class _Logo extends StatelessWidget {
  const _Logo();

  // dart format off
  static const List<Face> _faces = [
    Face.F, Face.D, Face.L,
    Face.R, Face.U, Face.B,
    Face.L, Face.F, Face.R,
  ];
  // dart format on

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: 28,
      child: GridView.count(
        crossAxisCount: 3,
        mainAxisSpacing: 1,
        crossAxisSpacing: 1,
        physics: const NeverScrollableScrollPhysics(),
        children: [
          for (final f in _faces)
            DecoratedBox(
              decoration: BoxDecoration(
                color: kFaceColors[f],
                borderRadius: BorderRadius.circular(1.8),
              ),
            ),
        ],
      ),
    );
  }
}
