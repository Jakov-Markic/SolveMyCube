import 'package:flutter/material.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_typography.dart';
import '../../../app/widgets/app_top_bar.dart';
import '../../../app/widgets/surface_card.dart';
import '../application/timer_controller.dart';

/// 09 Timer: scramble card, a large hold-anywhere timer card, and stats.
class TimerPage extends StatefulWidget {
  const TimerPage({super.key});

  @override
  State<TimerPage> createState() => _TimerPageState();
}

class _TimerPageState extends State<TimerPage> {
  final TimerController _timer = TimerController();

  @override
  void dispose() {
    _timer.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _timer,
      builder: (context, _) => Scaffold(
        appBar: AppTopBar(
          title: 'Timer',
          large: true,
          actions: [TopBarAction(icon: Icons.restart_alt, label: 'Reset', onPressed: _timer.reset)],
        ),
        body: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.page,
            AppSpacing.xs,
            AppSpacing.page,
            AppSpacing.lg,
          ),
          child: Column(
            spacing: AppSpacing.md,
            children: [
              _ScrambleCard(timer: _timer),
              Expanded(child: _TimerCard(timer: _timer)),
              _Stats(timer: _timer),
            ],
          ),
        ),
      ),
    );
  }
}

class _ScrambleCard extends StatelessWidget {
  const _ScrambleCard({required this.timer});

  final TimerController timer;

  @override
  Widget build(BuildContext context) {
    // Same 16 px above and below the text: the "New" button sits beside
    // the text, centred, instead of in a header row that adds top space.
    return SurfaceCard(
      padding: const EdgeInsets.fromLTRB(16, 16, 8, 16),
      child: Row(
        spacing: AppSpacing.sm,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: AppSpacing.xs,
              children: [
                Text(
                  'SCRAMBLE',
                  style: AppTextStyles.of(
                    context,
                  ).overline.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
                ),
                Text(timer.scramble, style: AppTextStyles.of(context).monoM),
              ],
            ),
          ),
          TextButton.icon(
            onPressed: timer.newScramble,
            icon: const Icon(Icons.refresh, size: 18),
            label: const Text('New'),
          ),
        ],
      ),
    );
  }
}

class _TimerCard extends StatelessWidget {
  const _TimerCard({required this.timer});

  final TimerController timer;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final tokens = AppTokens.of(context);
    final ready = timer.phase == TimerPhase.ready;
    final (label, color) = switch (timer.phase) {
      TimerPhase.holding => ('KEEP HOLDING', tokens.warning),
      TimerPhase.ready => ('READY · RELEASE TO START', tokens.success),
      TimerPhase.running => ('RUNNING · TAP TO STOP', scheme.primary),
      _ => ('HOLD TO START', scheme.onSurfaceVariant),
    };
    return Listener(
      onPointerDown: (_) => timer.press(),
      onPointerUp: (_) => timer.release(),
      child: SurfaceCard(
        borderColor: ready ? tokens.success : scheme.primary,
        padding: const EdgeInsets.all(20),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            spacing: 10,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: tokens.soft(color),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  label,
                  style: AppTextStyles.of(context).overline.copyWith(color: color),
                ),
              ),
              FittedBox(
                child: Text(
                  TimerController.format(timer.elapsed),
                  style: AppTextStyles.of(context).timer.copyWith(
                    color: ready ? tokens.success : null,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
              Text(
                'Hold anywhere on this card, release to start',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Stats extends StatelessWidget {
  const _Stats({required this.timer});

  final TimerController timer;

  @override
  Widget build(BuildContext context) {
    String show(Duration? d) => d == null ? '—' : TimerController.format(d);
    return Row(
      spacing: AppSpacing.sm,
      children: [
        _Stat('Best', show(timer.best), Icons.emoji_events_outlined),
        _Stat('Avg of 5', show(timer.averageOf5)),
        _Stat('Solves', '${timer.times.length}'),
      ],
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat(this.label, this.value, [this.icon]);

  final String label;
  final String value;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: SurfaceCard(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: AppSpacing.xs,
          children: [
            Row(
              spacing: AppSpacing.xs,
              children: [
                if (icon != null) Icon(icon, size: 14, color: AppTokens.of(context).warning),
                Flexible(
                  child: Text(
                    label,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
              ],
            ),
            FittedBox(child: Text(value, style: AppTextStyles.of(context).monoL)),
          ],
        ),
      ),
    );
  }
}
