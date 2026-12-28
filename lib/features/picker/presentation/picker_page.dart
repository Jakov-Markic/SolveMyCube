import 'package:cube_core/cube_core.dart';
import 'package:flutter/material.dart';

import '../../../app/routes.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/widgets/app_chip.dart';
import '../../../app/widgets/app_top_bar.dart';
import '../../../app/widgets/surface_card.dart';
import '../../home/presentation/puzzle_tile.dart';
import '../../visualize/thumbnail_cache.dart';

enum PuzzleFilter { all, cubes, other }

/// 11 Puzzle picker: ready puzzles first, then a centred 3-column grid of
/// preview-only puzzles, filtered by All / Cubes / Other.
class PickerPage extends StatefulWidget {
  const PickerPage({super.key});

  @override
  State<PickerPage> createState() => _PickerPageState();
}

class _PickerPageState extends State<PickerPage> {
  PuzzleFilter _filter = PuzzleFilter.all;

  static bool matches(PuzzleEntry entry, PuzzleFilter filter) => switch (filter) {
    PuzzleFilter.all => true,
    PuzzleFilter.cubes => entry.kind is NxN,
    PuzzleFilter.other => entry.kind is! NxN,
  };

  @override
  Widget build(BuildContext context) {
    final visible = PuzzleCatalog.all.where((e) => matches(e, _filter));
    final ready = visible.where((e) => e.isReady).toList();
    final preview = visible.where((e) => !e.isReady).toList();
    return Scaffold(
      appBar: AppTopBar(
        title: 'Choose puzzle',
        subtitle:
            '${PuzzleCatalog.ready.length} ready · '
            '${PuzzleCatalog.all.length - PuzzleCatalog.ready.length} in preview',
      ),
      body: ListView(
        padding: EdgeInsets.fromLTRB(
          AppSpacing.page,
          0,
          AppSpacing.page,
          pageBottomPadding(context, AppSpacing.lg),
        ),
        children: [
          Wrap(
            spacing: AppSpacing.sm,
            children: [
              for (final filter in PuzzleFilter.values)
                AppChip(
                  label: switch (filter) {
                    PuzzleFilter.all => 'All',
                    PuzzleFilter.cubes => 'Cubes',
                    PuzzleFilter.other => 'Other',
                  },
                  selected: filter == _filter,
                  onTap: () => setState(() => _filter = filter),
                ),
            ],
          ),
          if (ready.isNotEmpty) ...[
            const SectionLabel('Ready to solve'),
            const SizedBox(height: AppSpacing.sm),
            for (final entry in ready) _ReadyCard(entry: entry),
          ],
          if (preview.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.sm),
            const SectionLabel('Preview only · solvers coming'),
            const SizedBox(height: AppSpacing.md),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 10,
              runSpacing: 10,
              children: [
                for (final entry in preview)
                  PuzzleTile(
                    entry: entry,
                    width: 98,
                    height: 104,
                    onTap: () => AppRoutes.preview(context, entry.kind),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _ReadyCard extends StatelessWidget {
  const _ReadyCard({required this.entry});

  final PuzzleEntry entry;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return SurfaceCard(
      emphasised: true,
      padding: const EdgeInsets.fromLTRB(12, 10, 8, 10),
      onTap: () => AppRoutes.preview(context, entry.kind),
      child: Row(
        spacing: 14,
        children: [
          PuzzleThumbnail(kind: entry.kind, size: 60),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(entry.kind.name, style: text.labelLarge),
                Text('Scan, paint and solve', style: text.bodySmall),
              ],
            ),
          ),
          Icon(Icons.chevron_right, color: Theme.of(context).colorScheme.primary),
        ],
      ),
    );
  }
}
