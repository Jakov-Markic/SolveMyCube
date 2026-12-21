import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';

enum AppButtonVariant { primary, tonal, outline, ghost }

/// Design-system button: 52 px high (56 for main actions), radius 8,
/// optional leading icon. A null [onPressed] shows the disabled style.
class AppButton extends StatelessWidget {
  const AppButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.variant = AppButtonVariant.primary,
    this.icon,
    this.height = 52,
    this.expand = true,
  });

  final String label;
  final VoidCallback? onPressed;
  final AppButtonVariant variant;
  final IconData? icon;
  final double height;

  /// Fill the available width.
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final tokens = AppTokens.of(context);
    final (Color bg, Color fg, BorderSide side) = switch (variant) {
      AppButtonVariant.primary => (scheme.primary, scheme.onPrimary, BorderSide.none),
      AppButtonVariant.tonal => (tokens.soft(scheme.primary), scheme.primary, BorderSide.none),
      AppButtonVariant.outline => (
        Colors.transparent,
        scheme.onSurface,
        BorderSide(color: scheme.outlineVariant),
      ),
      AppButtonVariant.ghost => (Colors.transparent, scheme.primary, BorderSide.none),
    };
    final style = TextButton.styleFrom(
      backgroundColor: bg,
      foregroundColor: fg,
      disabledBackgroundColor: variant == AppButtonVariant.primary
          ? scheme.surfaceContainerHigh
          : Colors.transparent,
      disabledForegroundColor: scheme.onSurfaceVariant,
      minimumSize: Size(expand ? double.infinity : kTouchTarget, height),
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
      textStyle: Theme.of(context).textTheme.labelLarge,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.md), side: side),
    );
    final text = Text(label, overflow: TextOverflow.ellipsis);
    return icon == null
        ? TextButton(onPressed: onPressed, style: style, child: text)
        : TextButton.icon(
            onPressed: onPressed,
            style: style,
            icon: Icon(icon, size: 20),
            label: text,
          );
  }
}
