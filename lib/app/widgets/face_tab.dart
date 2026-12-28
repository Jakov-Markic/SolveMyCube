import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';

/// Face selector tab for the 2D painter: letter, centre-colour dot, and a
/// check once the face is complete.
class FaceTab extends StatelessWidget {
  const FaceTab({
    super.key,
    required this.letter,
    required this.centreColor,
    required this.isActive,
    required this.isDone,
    required this.onTap,
  });

  final String letter;
  final Color centreColor;
  final bool isActive;
  final bool isDone;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final success = AppTokens.of(context).success;
    return Semantics(
      selected: isActive,
      button: true,
      label: '$letter face${isDone ? ', complete' : ''}',
      child: Material(
        color: isActive ? scheme.primary : scheme.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          side: isActive ? BorderSide.none : BorderSide(color: scheme.outlineVariant),
        ),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppRadius.md),
          child: SizedBox(
            width: 50,
            height: 56,
            child: Stack(
              alignment: Alignment.center,
              children: [
                Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  spacing: AppSpacing.xs,
                  children: [
                    Text(
                      letter,
                      style: Theme.of(context).textTheme.labelLarge?.copyWith(
                        color: isActive ? scheme.onPrimary : scheme.onSurface,
                      ),
                    ),
                    Container(
                      width: 10,
                      height: 10,
                      decoration: BoxDecoration(
                        color: centreColor,
                        shape: BoxShape.circle,
                        border: Border.all(color: scheme.outlineVariant),
                      ),
                    ),
                  ],
                ),
                if (isDone)
                  Positioned(top: 4, right: 4, child: Icon(Icons.check, size: 12, color: success)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
