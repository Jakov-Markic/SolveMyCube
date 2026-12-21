import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_typography.dart';

enum MoveChipState { done, current, upcoming }

/// One move in the solution strip, in mono type, 44 px high.
class MoveChip extends StatelessWidget {
  const MoveChip({super.key, required this.move, required this.state, this.onTap});

  final String move;
  final MoveChipState state;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final tokens = AppTokens.of(context);
    final (Color bg, Color fg) = switch (state) {
      MoveChipState.current => (scheme.primary, scheme.onPrimary),
      MoveChipState.done => (tokens.soft(scheme.primary), scheme.onSurfaceVariant),
      MoveChipState.upcoming => (scheme.surfaceContainer, scheme.onSurface),
    };
    return Material(
      color: bg,
      borderRadius: BorderRadius.circular(AppRadius.md),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.md),
        child: Container(
          height: 44,
          constraints: const BoxConstraints(minWidth: 40),
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
          alignment: Alignment.center,
          child: Text(move, style: AppTextStyles.of(context).monoM.copyWith(color: fg)),
        ),
      ),
    );
  }
}
