import 'package:cube_core/cube_core.dart';
import 'package:flutter/material.dart';

import '../../../app/app_scope.dart';
import '../../../app/routes.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/widgets/app_button.dart';
import '../../../app/widgets/app_top_bar.dart';
import '../../../core/cube_face.dart';
import '../../visualize/puzzle_controller.dart';
import '../application/solution_controller.dart';
import 'solution_parts.dart';
import 'solve_error_view.dart';
import 'solved_page.dart';

/// 06 Solution player: animated 3D cube with the turn arrow, current-move
/// card in plain words, stage progress, move strip and player controls.
class SolutionPage extends StatefulWidget {
  const SolutionPage({super.key, required this.initialState, this.solverId});

  final CubeState initialState;

  /// Overrides the solver from Settings (tests).
  final String? solverId;

  @override
  State<SolutionPage> createState() => _SolutionPageState();
}

class _SolutionPageState extends State<SolutionPage> with SingleTickerProviderStateMixin {
  late final PuzzleController _puzzle;
  SolutionController? _controller;

  @override
  void initState() {
    super.initState();
    // Created eagerly: a lazy field would first be built in dispose() when
    // the error view never showed the puzzle, which is not allowed.
    _puzzle = PuzzleController(vsync: this, friction: 3);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_controller != null) return;
    final services = AppScope.of(context);
    final controller = SolutionController(
      initialState: widget.initialState,
      solverId: widget.solverId ?? services.settings.settings.solver.id,
      service: services.solveService,
    );
    controller.animator = (move) {
      _puzzle.speed = controller.speed;
      return _puzzle.animateTurn(move, widget.initialState.size);
    };
    _controller = controller;
    controller.load();
  }

  /// Opens the Solved summary. Only from the "See summary" button: the
  /// player stays open when the last move ends so it can be replayed.
  void _showSolved() {
    final c = _controller!;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        settings: const RouteSettings(name: '/solved'),
        builder: (_) => SolvedPage(
          moveCount: c.moves.length,
          stageCount: c.stages.length,
          elapsed: c.watch.elapsed,
          onReplay: () => c.seek(0),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _controller?.dispose();
    _puzzle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = _controller!;
    return ListenableBuilder(
      listenable: c,
      builder: (context, _) => switch (c.status) {
        SolutionStatus.failed => SolveErrorView(message: c.failure!.message),
        SolutionStatus.loading => const _Loading(),
        SolutionStatus.ready => _Player(controller: c, puzzle: _puzzle, onShowSummary: _showSolved),
      },
    );
  }
}

class _Loading extends StatelessWidget {
  const _Loading();

  @override
  Widget build(BuildContext context) => const Scaffold(
    appBar: AppTopBar(title: 'Solution', subtitle: 'Finding the moves…'),
    body: Center(child: CircularProgressIndicator()),
  );
}

class _Player extends StatelessWidget {
  const _Player({required this.controller, required this.puzzle, required this.onShowSummary});

  final SolutionController controller;
  final PuzzleController puzzle;
  final VoidCallback onShowSummary;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    final solverName = c.solverId.toUpperCase();
    return Scaffold(
      appBar: AppTopBar(
        title: 'Solution',
        subtitle: '$solverName · ${c.moves.length} moves',
        actions: [
          TopBarAction(
            icon: Icons.info_outline,
            label: 'Notation',
            onPressed: () => AppRoutes.notation(context, currentMove: c.currentMove),
          ),
        ],
      ),
      body: ListView(
        padding: EdgeInsets.fromLTRB(
          AppSpacing.page,
          AppSpacing.xs,
          AppSpacing.page,
          pageBottomPadding(context, AppSpacing.lg),
        ),
        children: [
          SolutionStage(controller: c, puzzle: puzzle, colors: kFaceColors),
          const SizedBox(height: AppSpacing.md),
          CurrentMoveCard(move: c.currentMove),
          const SizedBox(height: AppSpacing.md),
          if (c.stages.isNotEmpty) StageProgress(controller: c),
          const SizedBox(height: AppSpacing.md),
          MoveStrip(controller: c),
          const SizedBox(height: AppSpacing.lg),
          PlayerControls(controller: c),
          if (c.isDone) ...[
            const SizedBox(height: AppSpacing.lg),
            AppButton(
              label: 'See summary',
              icon: Icons.emoji_events_outlined,
              variant: AppButtonVariant.ghost,
              height: kTouchTarget,
              onPressed: onShowSummary,
            ),
          ],
        ],
      ),
    );
  }
}
