import 'package:flutter/material.dart';

import '../../../app/theme/app_spacing.dart';
import '../../../app/widgets/surface_card.dart';

/// "Scan with camera" / "Paint colours by hand" choice. The recommended
/// one has a filled icon, a primary border and a RECOMMENDED badge.
class InputChoiceCard extends StatelessWidget {
  const InputChoiceCard({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.recommended = false,
    this.enabled = true,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final bool recommended;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final emphasised = recommended && enabled;
    return Opacity(
      opacity: enabled ? 1 : 0.5,
      child: SurfaceCard(
        emphasised: emphasised,
        onTap: enabled ? onTap : null,
        padding: const EdgeInsets.fromLTRB(14, 14, 8, 14),
        child: Row(
          spacing: 14,
          children: [
            CircleAvatar(
              radius: 22,
              backgroundColor: emphasised ? scheme.primary : scheme.surfaceContainer,
              child: Icon(icon, color: emphasised ? scheme.onPrimary : scheme.onSurface),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: AppSpacing.xs,
                children: [
                  Wrap(
                    spacing: AppSpacing.sm,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(title, style: text.labelLarge),
                      if (emphasised) _Badge(scheme.primary),
                    ],
                  ),
                  Text(enabled ? subtitle : 'Coming soon', style: text.bodySmall),
                ],
              ),
            ),
            Icon(Icons.chevron_right, color: emphasised ? scheme.primary : scheme.onSurfaceVariant),
          ],
        ),
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge(this.color);

  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadius.sm),
        border: Border.all(color: color),
      ),
      child: Text(
        'RECOMMENDED',
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.bold,
          letterSpacing: 0.8,
          color: color,
        ),
      ),
    );
  }
}
