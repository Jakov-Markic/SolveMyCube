import 'package:flutter/material.dart';

import '../../../app/theme/app_spacing.dart';
import '../../../app/widgets/app_button.dart';
import '../../../app/widgets/app_top_bar.dart';

/// Shown when the cube can't be solved: explains why and offers a way back
/// to the sticker editor (the page that opened the solution).
class SolveErrorView extends StatelessWidget {
  const SolveErrorView({super.key, required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: const AppTopBar(title: 'Solution'),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            spacing: AppSpacing.lg,
            children: [
              Icon(Icons.error_outline, size: 48, color: scheme.error),
              Text(
                message,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              AppButton(
                label: 'Back to stickers',
                icon: Icons.edit,
                onPressed: () => Navigator.of(context).maybePop(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
