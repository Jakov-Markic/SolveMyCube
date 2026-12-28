import 'package:cube_core/cube_core.dart';
import 'package:flutter/material.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_typography.dart';
import '../../../app/widgets/app_button.dart';
import '../../../app/widgets/surface_card.dart';
import '../../../core/cube_face.dart';

/// 07 Move notation sheet: faces on their real colours, modifiers, and the
/// current move highlighted. Content is for the cube family (N×N).
class NotationSheet extends StatelessWidget {
  const NotationSheet({super.key, this.currentMove});

  final String? currentMove;

  static const List<(Face, Face)> _pairs = [(Face.U, Face.D), (Face.L, Face.R), (Face.F, Face.B)];

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final current = currentMove == null ? null : MoveDescription.parse(currentMove!);
    final currentLetter = current == null || current.isRotation
        ? null
        : currentMove![0].toUpperCase();
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(AppSpacing.page, 0, AppSpacing.page, AppSpacing.xl),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 10,
          children: [
            Text('Move notation', style: text.headlineMedium),
            Text(
              'Each letter is one face. A plain letter means: turn that face '
              '90° clockwise, as if you were looking straight at it.',
              style: text.bodyMedium,
            ),
            if (current != null) _NowBanner(token: currentMove!, d: current),
            for (final (a, b) in _pairs)
              Row(
                spacing: AppSpacing.sm,
                children: [
                  _FaceKey(face: a, isCurrent: currentLetter == a.name),
                  _FaceKey(face: b, isCurrent: currentLetter == b.name),
                ],
              ),
            const SectionLabel('Modifiers'),
            const _Modifier('R', 'Clockwise, 90°'),
            const _Modifier("R'", 'Counter-clockwise, 90° (say "R prime")'),
            const _Modifier('R2', 'Half turn, 180°'),
            Text(
              'x · y · z rotate the whole cube. Lowercase r (or Rw) turns two layers.',
              style: text.bodySmall,
            ),
            AppButton(label: 'Got it', height: 56, onPressed: () => Navigator.of(context).pop()),
          ],
        ),
      ),
    );
  }
}

class _NowBanner extends StatelessWidget {
  const _NowBanner({required this.token, required this.d});

  final String token;
  final MoveDescription d;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppTokens.of(context).soft(scheme.primary),
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
      child: Row(
        spacing: 10,
        children: [
          Text(token, style: AppTextStyles.of(context).monoL.copyWith(color: scheme.primary)),
          Expanded(
            child: Text(
              'Your move now: ${d.title.toLowerCase().replaceAll(' ·', ',')}.',
              style: Theme.of(context).textTheme.labelMedium,
            ),
          ),
        ],
      ),
    );
  }
}

class _FaceKey extends StatelessWidget {
  const _FaceKey({required this.face, required this.isCurrent});

  final Face face;
  final bool isCurrent;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Expanded(
      child: Container(
        height: 48,
        padding: const EdgeInsets.symmetric(horizontal: 10),
        decoration: BoxDecoration(
          color: scheme.surfaceContainer,
          borderRadius: BorderRadius.circular(AppRadius.md),
          border: Border.all(color: isCurrent ? scheme.primary : Colors.transparent, width: 2),
        ),
        child: Row(
          spacing: 10,
          children: [
            Container(
              width: 28,
              height: 28,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: kFaceColors[face],
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                face.name,
                style: AppTextStyles.of(context).monoM.copyWith(color: const Color(0xFF0B0F14)),
              ),
            ),
            Text(kFaceNames[face]!, style: Theme.of(context).textTheme.labelLarge),
          ],
        ),
      ),
    );
  }
}

class _Modifier extends StatelessWidget {
  const _Modifier(this.token, this.meaning);

  final String token;
  final String meaning;

  @override
  Widget build(BuildContext context) {
    return Row(
      spacing: AppSpacing.md,
      children: [
        Container(
          width: 40,
          height: 32,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surfaceContainer,
            borderRadius: BorderRadius.circular(6),
          ),
          child: Text(token, style: AppTextStyles.of(context).monoM),
        ),
        Expanded(child: Text(meaning, style: Theme.of(context).textTheme.bodyMedium)),
      ],
    );
  }
}
