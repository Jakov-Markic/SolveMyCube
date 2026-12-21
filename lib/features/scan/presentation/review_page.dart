import 'package:cube_core/cube_core.dart';
import 'package:flutter/material.dart';

import '../../../app/routes.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/cube_colors.dart';
import '../../../app/widgets/app_button.dart';
import '../../../app/widgets/app_top_bar.dart';
import '../../../app/widgets/surface_card.dart';
import '../../solve/application/solve_service.dart';
import '../../visualize/puzzle_controller.dart';
import '../../visualize/puzzle_view.dart';
import '../application/scan_session.dart';
import 'cube_net.dart';

/// 04 Review: shows what the scan understood (3D + full net) and any issue
/// in plain words before solving. Solve stays disabled until it is valid.
class ReviewPage extends StatefulWidget {
  const ReviewPage({super.key, required this.session});

  final ScanSession session;

  @override
  State<ReviewPage> createState() => _ReviewPageState();
}

class _ReviewPageState extends State<ReviewPage> with SingleTickerProviderStateMixin {
  late final PuzzleController _puzzle = PuzzleController(vsync: this, friction: 3);

  @override
  void dispose() {
    _puzzle.dispose();
    super.dispose();
  }

  void _fix() => AppRoutes.manualInput(context, session: widget.session);

  @override
  Widget build(BuildContext context) {
    final session = widget.session;
    final validation = session.validate();
    final problems = <int>{
      for (final e in validation?.errors ?? const <ValidationError>[]) ...e.facelets,
    };
    final issueCount = session.remaining > 0 ? 1 : (validation?.errors.length ?? 0);
    final unpainted = CubeColors.of(context).unpainted;
    return Scaffold(
      appBar: AppTopBar(
        title: 'Check your cube',
        subtitle:
            '${session.paintedCount} of ${session.faceletCount} stickers · '
            '$issueCount issue${issueCount == 1 ? '' : 's'}',
      ),
      body: ListView(
        padding: EdgeInsets.fromLTRB(
          AppSpacing.page,
          AppSpacing.sm,
          AppSpacing.page,
          pageBottomPadding(context, AppSpacing.page),
        ),
        children: [
          SurfaceCard(
            child: Column(
              spacing: AppSpacing.sm,
              children: [
                SizedBox(
                  height: 190,
                  child: PuzzleView(
                    kind: NxN(session.size),
                    controller: _puzzle,
                    stickerColors: [
                      for (var i = 0; i < session.faceletCount; i++)
                        session.colorAt(i) ?? unpainted,
                    ],
                    highlights: problems,
                    onStickerTap: (_) => _fix(),
                  ),
                ),
                Text(
                  'Tap any sticker to change its colour',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          if (issueCount > 0)
            _IssueBanner(
              title: session.remaining > 0
                  ? '${session.remaining} stickers not scanned'
                  : SolveFailure.hint(validation!.errors.first.type),
              onFix: _fix,
            ),
          const SizedBox(height: 14),
          SurfaceCard(
            child: Column(
              spacing: 10,
              children: [
                const SectionLabel('All stickers'),
                CubeNet(session: session, highlights: problems),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          Row(
            spacing: AppSpacing.md,
            children: [
              Expanded(
                child: AppButton(
                  label: 'Rescan',
                  icon: Icons.photo_camera,
                  variant: AppButtonVariant.outline,
                  height: 56,
                  onPressed: () => Navigator.of(context).maybePop(),
                ),
              ),
              Expanded(
                child: AppButton(
                  label: 'Solve',
                  icon: Icons.play_arrow,
                  height: 56,
                  onPressed: issueCount == 0
                      ? () => AppRoutes.solution(context, session.toCubeState()!)
                      : null,
                ),
              ),
            ],
          ),
          if (issueCount > 0)
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.sm),
              child: Text(
                'Fix $issueCount issue${issueCount == 1 ? '' : 's'} to solve',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
        ],
      ),
    );
  }
}

class _IssueBanner extends StatelessWidget {
  const _IssueBanner({required this.title, required this.onFix});

  final String title;
  final VoidCallback onFix;

  @override
  Widget build(BuildContext context) {
    final danger = Theme.of(context).colorScheme.error;
    return SurfaceCard(
      borderColor: danger,
      fillColor: AppTokens.of(context).soft(danger),
      padding: const EdgeInsets.fromLTRB(14, 12, 8, 12),
      child: Row(
        spacing: AppSpacing.md,
        children: [
          Icon(Icons.warning_amber, color: danger),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(_capitalise(title), style: Theme.of(context).textTheme.labelLarge),
                Text(
                  'The stickers involved are highlighted on the cube and in the net.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
          TextButton(onPressed: onFix, child: const Text('Fix')),
        ],
      ),
    );
  }

  static String _capitalise(String s) => s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);
}
