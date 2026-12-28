import 'package:cube_core/cube_core.dart';
import 'package:flutter/material.dart';

import '../../../app/theme/app_spacing.dart';

/// ‹ previous · name + caption + dots · next ›. Swiping horizontally on the
/// switcher (not on the cube) also changes the puzzle.
class FamilySwitcher extends StatelessWidget {
  const FamilySwitcher({
    super.key,
    required this.family,
    required this.current,
    required this.onChanged,
  });

  final PuzzleFamily family;
  final PuzzleKind current;
  final ValueChanged<PuzzleKind> onChanged;

  /// Swipe speed (px/s) that counts as a swipe to the neighbour.
  static const double _swipeVelocity = 200;

  @override
  Widget build(BuildContext context) {
    final index = family.indexOf(current);
    final members = family.members;
    final previous = index > 0 ? members[index - 1] : null;
    final next = index < members.length - 1 ? members[index + 1] : null;
    final scheme = Theme.of(context).colorScheme;
    return GestureDetector(
      onHorizontalDragEnd: (details) {
        final v = details.primaryVelocity ?? 0;
        if (v < -_swipeVelocity && next != null) onChanged(next);
        if (v > _swipeVelocity && previous != null) onChanged(previous);
      },
      child: Container(
        height: 72,
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
        decoration: BoxDecoration(
          color: scheme.surfaceContainer,
          borderRadius: BorderRadius.circular(AppRadius.lg),
        ),
        child: Row(
          children: [
            _Neighbour(kind: previous, icon: Icons.chevron_left, onTap: onChanged),
            Expanded(
              child: _Current(family: family, current: current, index: index),
            ),
            _Neighbour(kind: next, icon: Icons.chevron_right, onTap: onChanged),
          ],
        ),
      ),
    );
  }
}

class _Current extends StatelessWidget {
  const _Current({required this.family, required this.current, required this.index});

  final PuzzleFamily family;
  final PuzzleKind current;
  final int index;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      spacing: 2,
      children: [
        Text(current.shortName, style: text.headlineMedium),
        Text(family.caption, style: text.bodySmall),
        if (family.members.length > 1)
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            spacing: AppSpacing.xs,
            children: [
              for (var i = 0; i < family.members.length; i++)
                AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  width: i == index ? 14 : 5,
                  height: 5,
                  decoration: BoxDecoration(
                    color: i == index ? scheme.primary : scheme.outlineVariant,
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
            ],
          ),
      ],
    );
  }
}

class _Neighbour extends StatelessWidget {
  const _Neighbour({required this.kind, required this.icon, required this.onTap});

  final PuzzleKind? kind;
  final IconData icon;
  final ValueChanged<PuzzleKind> onTap;

  @override
  Widget build(BuildContext context) {
    final target = kind;
    return SizedBox(
      width: 56,
      child: target == null
          ? null
          : InkWell(
              borderRadius: BorderRadius.circular(AppRadius.md),
              onTap: () => onTap(target),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(icon),
                  Text(
                    target.shortName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
    );
  }
}
