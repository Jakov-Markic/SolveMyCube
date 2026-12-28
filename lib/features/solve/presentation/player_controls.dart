import 'package:flutter/material.dart';

import '../../../app/theme/app_spacing.dart';
import '../application/solution_controller.dart';

/// Scrubber, then restart · previous · play/pause · next · speed.
class PlayerControls extends StatelessWidget {
  const PlayerControls({super.key, required this.controller});

  final SolutionController controller;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final total = c.moves.length;
    return Column(
      spacing: AppSpacing.md,
      children: [
        Row(
          children: [
            Text('${c.step}', style: text.bodySmall),
            Expanded(
              child: Slider(
                value: c.step.toDouble(),
                max: total == 0 ? 1 : total.toDouble(),
                divisions: total == 0 ? null : total,
                onChanged: total == 0 ? null : (v) => c.seek(v.round()),
              ),
            ),
            Text('$total', style: text.bodySmall),
          ],
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            IconButton(
              tooltip: 'Restart',
              icon: const Icon(Icons.replay),
              onPressed: () => c.seek(0),
            ),
            IconButton.filledTonal(
              tooltip: 'Previous move',
              iconSize: 28,
              constraints: const BoxConstraints.tightFor(width: 56, height: 56),
              icon: const Icon(Icons.skip_previous),
              onPressed: c.step > 0 ? c.previous : null,
            ),
            IconButton.filled(
              tooltip: c.isPlaying ? 'Pause' : 'Play',
              iconSize: 36,
              constraints: const BoxConstraints.tightFor(width: 72, height: 72),
              icon: Icon(c.isPlaying ? Icons.pause : Icons.play_arrow),
              onPressed: total == 0 ? null : c.togglePlay,
            ),
            IconButton.filledTonal(
              tooltip: 'Next move',
              iconSize: 28,
              constraints: const BoxConstraints.tightFor(width: 56, height: 56),
              icon: const Icon(Icons.skip_next),
              onPressed: c.step < total ? c.next : null,
            ),
            OutlinedButton(
              onPressed: c.cycleSpeed,
              style: OutlinedButton.styleFrom(
                shape: const CircleBorder(),
                minimumSize: const Size(kTouchTarget, kTouchTarget),
                padding: EdgeInsets.zero,
                side: BorderSide(color: scheme.outlineVariant),
              ),
              child: Text('${_speedLabel(c.speed)}×'),
            ),
          ],
        ),
      ],
    );
  }

  static String _speedLabel(double speed) =>
      speed == speed.roundToDouble() ? speed.toInt().toString() : '$speed';
}
