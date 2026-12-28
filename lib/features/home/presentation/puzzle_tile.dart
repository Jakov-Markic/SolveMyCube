import 'package:cube_core/cube_core.dart';
import 'package:flutter/material.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../visualize/thumbnail_cache.dart';

/// Puzzle tile with 3D thumbnail, name and Ready/Soon status. Ready tiles
/// have a primary border and soft fill; others are dimmed with a lock.
class PuzzleTile extends StatelessWidget {
  const PuzzleTile({
    super.key,
    required this.entry,
    required this.onTap,
    this.height = 104,
    this.width,
    this.thumbSize = 50,
  });

  final PuzzleEntry entry;
  final VoidCallback onTap;
  final double height;
  final double? width;
  final double thumbSize;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final tokens = AppTokens.of(context);
    final ready = entry.isReady;
    final statusColor = ready ? tokens.success : scheme.onSurfaceVariant;
    return Semantics(
      button: true,
      label: '${entry.kind.shortName}, ${ready ? 'ready' : 'coming soon'}',
      excludeSemantics: true,
      child: Material(
        color: ready ? tokens.soft(scheme.primary) : scheme.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.lg),
          side: BorderSide(
            color: ready ? scheme.primary : scheme.outlineVariant,
            width: ready ? 2 : 1,
          ),
        ),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppRadius.lg),
          child: SizedBox(
            height: height,
            width: width,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              spacing: 6,
              children: [
                PuzzleThumbnail(kind: entry.kind, size: thumbSize, opacity: ready ? 1 : 0.55),
                Text(
                  entry.kind.shortName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                    color: ready ? scheme.onSurface : scheme.onSurfaceVariant,
                  ),
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  spacing: 3,
                  children: [
                    Icon(ready ? Icons.check : Icons.lock_outline, size: 12, color: statusColor),
                    Text(
                      ready ? 'Ready' : 'Soon',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(color: statusColor),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
