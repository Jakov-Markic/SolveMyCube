import 'package:cube_core/cube_core.dart';
import 'package:flutter/material.dart';

import '../../../app/app_scope.dart';
import '../../../app/routes.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/widgets/app_top_bar.dart';
import '../../../app/widgets/surface_card.dart';
import '../../visualize/puzzle_controller.dart';
import '../../visualize/puzzle_view.dart';
import '../../visualize/thumbnail_cache.dart';
import 'family_switcher.dart';
import 'input_choice_card.dart';

/// 02 Puzzle preview: large spinnable 3D view, family switcher, and the
/// input choice (scan recommended, paint by hand), enabled per capability.
class PreviewPage extends StatefulWidget {
  const PreviewPage({super.key, required this.initialKind});

  final PuzzleKind initialKind;

  @override
  State<PreviewPage> createState() => _PreviewPageState();
}

class _PreviewPageState extends State<PreviewPage> with SingleTickerProviderStateMixin {
  late PuzzleEntry _entry = PuzzleCatalog.entryFor(widget.initialKind);

  /// Low friction: a long, smooth coast like a fidget spinner.
  late final PuzzleController _controller = PuzzleController(
    vsync: this,
    friction: 1.2,
    home: defaultOrientation(widget.initialKind),
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _select(PuzzleKind kind) {
    setState(() => _entry = PuzzleCatalog.entryFor(kind));
    _controller
      ..home = defaultOrientation(kind)
      ..resetToFront();
  }

  @override
  Widget build(BuildContext context) {
    final kind = _entry.kind;
    final ready = _entry.isReady;
    return Scaffold(
      appBar: AppTopBar(
        title: kind.name,
        subtitle: ready ? 'Ready · scan or paint it' : 'Preview only · solver coming',
        actions: [
          IconButton(
            tooltip: 'Move notation',
            icon: const Icon(Icons.info_outline),
            onPressed: () => AppRoutes.notation(context),
          ),
        ],
      ),
      body: ListView(
        padding: EdgeInsets.fromLTRB(
          AppSpacing.page,
          AppSpacing.sm,
          AppSpacing.page,
          pageBottomPadding(context, AppSpacing.page),
        ),
        children: [
          _Stage(kind: kind, controller: _controller),
          const SizedBox(height: 14),
          FamilySwitcher(family: _entry.family, current: kind, onChanged: _select),
          const SizedBox(height: 14),
          Text(
            ready ? 'How do you want to enter your cube?' : 'Scanning and solving are coming soon',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 14),
          InputChoiceCard(
            icon: Icons.photo_camera,
            title: 'Scan with camera',
            subtitle: 'Guided, face by face · about 30 s',
            recommended: true,
            enabled: _entry.can(PuzzleCapability.scan),
            onTap: () => AppRoutes.scan(context),
          ),
          const SizedBox(height: 14),
          InputChoiceCard(
            icon: Icons.grid_view,
            title: 'Paint colours by hand',
            subtitle: 'Tap stickers on a 3D cube',
            enabled: _entry.can(PuzzleCapability.manualInput),
            onTap: () => AppRoutes.manualInput(context),
          ),
          if (ready) const _SolverRow(),
        ],
      ),
    );
  }
}

class _Stage extends StatelessWidget {
  const _Stage({required this.kind, required this.controller});

  final PuzzleKind kind;
  final PuzzleController controller;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return SurfaceCard(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
      child: Column(
        spacing: AppSpacing.sm,
        children: [
          SizedBox(
            height: 220,
            child: PuzzleView(kind: kind, controller: controller),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            spacing: 6,
            children: [
              Icon(
                Icons.touch_app_outlined,
                size: 14,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
              Flexible(
                child: Text(
                  'Flick to spin · double-tap for front view',
                  overflow: TextOverflow.ellipsis,
                  style: text.bodySmall,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// "Solver: CFOP — Change in Settings" row under the input choice. The link opens Settings with the solver box highlighted.
class _SolverRow extends StatelessWidget {
  const _SolverRow();

  @override
  Widget build(BuildContext context) {
    final settings = AppScope.of(context).settings;
    final scheme = Theme.of(context).colorScheme;
    return ListenableBuilder(
      listenable: settings,
      builder: (context, _) => SizedBox(
        height: kTouchTarget,
        child: Row(
          spacing: AppSpacing.sm,
          children: [
            Icon(Icons.route, size: 18, color: scheme.onSurfaceVariant),
            Expanded(
              child: Text(
                'Solver: ${settings.settings.solver.shortName}',
                overflow: TextOverflow.ellipsis,
                style: Theme.of(
                  context,
                ).textTheme.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
              ),
            ),
            TextButton(
              onPressed: () => AppRoutes.solverSettings(context),
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
              ),
              child: const Text('Change in Settings'),
            ),
          ],
        ),
      ),
    );
  }
}
