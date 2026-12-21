import 'package:flutter/material.dart';

import '../theme/app_spacing.dart';

/// Top bar: optional back button, title + subtitle, actions. [large] is the
/// tab-root style (Timer, Settings) with a bigger title and no back button.
class AppTopBar extends StatelessWidget implements PreferredSizeWidget {
  const AppTopBar({
    super.key,
    required this.title,
    this.subtitle,
    this.actions = const [],
    this.large = false,
    this.leading,
  });

  final String title;
  final String? subtitle;
  final List<Widget> actions;
  final bool large;
  final Widget? leading;

  @override
  Size get preferredSize => const Size.fromHeight(64);

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final canPop = !large && Navigator.of(context).canPop();
    return SafeArea(
      bottom: false,
      child: SizedBox(
        height: 64,
        child: Row(
          children: [
            if (leading != null)
              leading!
            else if (canPop)
              const BackButton()
            else
              const SizedBox(width: AppSpacing.page),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    overflow: TextOverflow.ellipsis,
                    style: large ? text.headlineLarge : text.titleMedium,
                  ),
                  if (subtitle != null)
                    Text(subtitle!, overflow: TextOverflow.ellipsis, style: text.bodySmall),
                ],
              ),
            ),
            ...actions,
            const SizedBox(width: AppSpacing.sm),
          ],
        ),
      ),
    );
  }
}

/// Labelled icon button for top bars ("History", "Clear", "Notation").
class TopBarAction extends StatelessWidget {
  const TopBarAction({super.key, required this.icon, required this.label, required this.onPressed});

  final IconData icon;
  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return OutlinedButton.icon(
      onPressed: onPressed,
      icon: Icon(icon, size: 18),
      label: Text(label),
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(kTouchTarget, 40),
        foregroundColor: scheme.onSurface,
        side: BorderSide(color: scheme.outlineVariant),
        shape: const StadiumBorder(),
      ),
    );
  }
}
