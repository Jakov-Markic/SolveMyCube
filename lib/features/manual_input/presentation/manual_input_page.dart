import 'package:flutter/material.dart';

import '../../../app/routes.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/widgets/app_button.dart';
import '../../../app/widgets/app_top_bar.dart';
import '../../../app/widgets/mode_switch.dart';
import '../../../app/widgets/surface_card.dart';
import '../../../core/cube_face.dart';
import '../../scan/application/scan_session.dart';
import '../application/manual_input_controller.dart';
import 'color_palette_dialog.dart';
import 'paint_2d_view.dart';
import 'paint_3d_view.dart';
import 'palette_row.dart';

/// 05 / 05b Manual input: paint on the 3D cube (default) or face by face
/// in 2D, with a palette that counts each colour.
class ManualInputPage extends StatefulWidget {
  const ManualInputPage({super.key, this.initialSession});

  final ScanSession? initialSession;

  @override
  State<ManualInputPage> createState() => _ManualInputPageState();
}

class _ManualInputPageState extends State<ManualInputPage> {
  late final ManualInputController _controller = ManualInputController(
    session: widget.initialSession,
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _editColours() async {
    final palette = _controller.session.palette;
    final picked = await showDialog<List<Color>>(
      context: context,
      builder: (_) =>
          ColorPaletteDialog(initialSelection: [for (final f in Face.values) palette[f]!]),
    );
    if (picked == null || picked.length != Face.values.length) return;
    _controller.setPalette({for (final f in Face.values) f: picked[f.index]});
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) => Scaffold(
        appBar: AppTopBar(
          title: 'Paint your cube',
          subtitle: '3×3 · tap stickers to paint',
          actions: [
            TopBarAction(icon: Icons.restart_alt, label: 'Clear', onPressed: _controller.clear),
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
            _Progress(session: _controller.session),
            const SizedBox(height: 14),
            ModeSwitch<PaintMode>(
              value: _controller.mode,
              onChanged: _controller.setMode,
              options: const [
                ModeOption(PaintMode.threeD, '3D cube', icon: Icons.view_in_ar),
                ModeOption(PaintMode.twoD, '2D faces', icon: Icons.grid_view),
              ],
            ),
            const SizedBox(height: 14),
            if (_controller.mode == PaintMode.threeD)
              Paint3DView(controller: _controller)
            else
              Paint2DView(controller: _controller),
            const SizedBox(height: 14),
            PaletteRow(controller: _controller, onEdit: _editColours),
            const SizedBox(height: AppSpacing.xl),
            AppButton(
              label: _controller.solveLabel,
              icon: _controller.canSolve ? Icons.play_arrow : null,
              height: 56,
              onPressed: _controller.canSolve
                  ? () => AppRoutes.solution(context, _controller.session.toCubeState()!)
                  : null,
            ),
          ],
        ),
      ),
    );
  }
}

class _Progress extends StatelessWidget {
  const _Progress({required this.session});

  final ScanSession session;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    return Column(
      spacing: 6,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                '${session.paintedCount} of ${session.faceletCount} stickers set',
                style: text.labelMedium,
              ),
            ),
            Text(
              '${session.remaining} left',
              style: text.labelMedium?.copyWith(color: scheme.primary),
            ),
          ],
        ),
        AppProgressBar(value: session.paintedCount / session.faceletCount),
      ],
    );
  }
}
